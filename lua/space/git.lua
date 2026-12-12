local project = require "space.project"

local function fail(message)
  vim.notify(message, vim.log.levels.ERROR, { title = "Git" })
end

local function map(key, desc, action, visual)
  vim.keymap.set(visual and { "n", "x" } or "n", "<leader>g" .. key, function()
    local root = vim.fs.root(project.dir(), ".git")
    if not root then
      return fail "No Git repository found for this buffer"
    end
    action(root)
  end, { desc = desc })
end

for key, popup in pairs { C = "commit", p = "pull", P = "push", M = "merge" } do
  map(key, "Git " .. popup, function(root)
    require("neogit").open { popup, cwd = root, no_expand = true }
  end)
end
map("d", "Diff current file", function()
  require("gitsigns").diffthis()
end)
map("r", "Reset current hunk", function()
  require("gitsigns").reset_hunk()
end)
map("ff", "Find Git files", function(root)
  require("telescope.builtin").git_files { cwd = root, show_untracked = false }
end)
map("fl", "Current file history", function(root)
  require("telescope.builtin").git_bcommits { cwd = root }
end)
map("fd", "Open Git diff", function(root)
  require("diffview").open { "-C" .. root }
end)

local function grep(root, term)
  if term == "" then
    return fail "No word or selection to search for"
  end
  local args = { "git", "-c", "core.quotepath=false", "grep", "--no-color", "-I", "--line-number", "--column" }
  if term then
    table.insert(args, "--fixed-strings")
  end
  local picker = require "telescope.builtin"
  local search = term and picker.grep_string or picker.live_grep
  search { cwd = root, prompt_title = "Git grep", vimgrep_arguments = args, search = term, use_regex = true }
end
map("/", "Git grep", grep)
map("*", "Git grep word or selection", function(root)
  grep(root, project.term())
end, true)

local function read(root, args, optional)
  local result = vim.system(vim.list_extend({ "git" }, args), { cwd = root, text = true }):wait()
  if optional and result.code == 1 then
    return ""
  end
  if result.code ~= 0 then
    return fail(result.stderr ~= "" and result.stderr or "Failed to read Git " .. args[1])
  end
  return (result.stdout:gsub("\n$", ""))
end

local function browse(root, copy, permanent)
  local name = vim.api.nvim_buf_get_name(0)
  if vim.bo.buftype ~= "" or name == "" then
    return fail "Open a tracked file first"
  end
  local path = read(root, { "ls-files", "--error-unmatch", "--", name })
  if not path then
    return
  end
  local opts = { what = "file" }
  if vim.fn.mode() ~= "n" then
    local first, last = vim.fn.line "v", vim.fn.line "."
    opts.line_start, opts.line_end = math.min(first, last), math.max(first, last)
    vim.cmd.normal { "\27", bang = true }
  end
  if permanent then
    opts.what = "permalink"
    opts.commit = read(root, { "rev-parse", "--verify", "HEAD" })
    if not opts.commit then
      return
    end
  end
  if copy then
    opts.notify = false
    opts.open = function(url)
      vim.fn.setreg("+", url)
      vim.notify("Copied " .. url)
    end
  end
  require("snacks").gitbrowse.open(opts)
end
map("o", "Open file on remote", browse, true)
map("ho", "Open file or selection on remote", browse, true)
map("ll", "Copy remote file link", function(root)
  browse(root, true)
end, true)
map("lp", "Copy permanent file link", function(root)
  browse(root, true, true)
end, true)

-- Start each step only after the preceding command completed successfully.
local function publish(root, message)
  local steps = { { "git", "add", "-A" }, { "git", "commit", "-m", message }, { "git", "push" } }
  local function run(index)
    local cmd = steps[index]
    vim.system(
      cmd,
      { cwd = root, text = true },
      vim.schedule_wrap(function(result)
        local output = vim.trim(result.stdout .. result.stderr)
        if result.code ~= 0 or result.signal ~= 0 then
          return fail("git " .. cmd[2] .. " failed\n" .. output)
        end
        if steps[index + 1] then
          run(index + 1)
        else
          vim.notify("Committed and pushed\n" .. output)
        end
      end)
    )
  end
  run(1)
end

map("g", "Confirm stage all, commit and push", function(root)
  local branch_args = { "symbolic-ref", "--short", "HEAD" }
  local status_args = {
    "--no-optional-locks",
    "-c",
    "core.quotepath=false",
    "status",
    "--porcelain=v1",
    "--untracked-files=all",
    "--ignore-submodules=none",
  }
  local branch = read(root, branch_args)
  if not branch then
    return
  end
  local changes = read(root, status_args)
  if not changes then
    return
  end
  if changes == "" then
    return vim.notify "No changes to commit"
  end
  local message = read(root, { "config", "--get", "lx.defaultCommitMessage" }, true)
  if not message then
    return
  end
  if vim.trim(message) == "" then
    message = "A commit"
  end
  local prompt = table.concat({
    "Repository: " .. root,
    "Branch: " .. branch,
    "Message: " .. message,
    "",
    changes,
    "",
    "Stage ALL changes, commit and push?",
  }, "\n")
  if vim.fn.confirm(prompt, "&Cancel\n&Yes", 1) ~= 2 then
    return
  end
  if branch ~= read(root, branch_args) or changes ~= read(root, status_args) then
    return fail "Branch or file list changed. Review the changes again."
  end
  publish(root, message)
end)
