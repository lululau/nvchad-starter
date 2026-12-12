local M = {}
local api, fn = vim.api, vim.fn

function M.dir()
  local name = api.nvim_buf_get_name(0)
  if vim.bo.buftype ~= "" or name == "" then
    return fn.getcwd()
  end
  return fn.isdirectory(name) == 1 and name or vim.fs.dirname(name)
end

function M.root()
  local dir = M.dir()
  local config = package.loaded["project_nvim.config"]
  local options = config and config.options or {}
  -- Only consider servers attached to this buffer, even with several projects open.
  for _, client in ipairs(vim.lsp.get_clients { bufnr = 0 }) do
    local root = client.root_dir
    if root and not vim.tbl_contains(options.ignore_lsp or {}, client.name) and vim.fs.relpath(root, dir) then
      return vim.fs.normalize(root)
    end
  end
  return vim.fs.root(dir, options.patterns or { ".git", ".projectile" }) or fn.getcwd()
end

local function warn(message)
  vim.notify(message, vim.log.levels.WARN)
end

local function map(key, desc, action, visual)
  vim.keymap.set(visual and { "n", "x" } or "n", "<leader>" .. key, action, { desc = desc })
end

local function telescope(name, opts)
  require("telescope.builtin")[name](opts)
end

map("pb", "Project buffers", function()
  telescope("buffers", { cwd = M.root(), sort_mru = true })
end)
map("pr", "Recent project files", function()
  telescope("oldfiles", { cwd = M.root(), include_current_session = true })
end)
map("p.", "Find files near current file", function()
  telescope(
    "find_files",
    { cwd = M.dir(), hidden = true, find_command = { "rg", "--files", "-g", "!.git", "-g", "!node_modules" } }
  )
end)
map("pd", "Find project directory", function()
  local root = M.root()
  telescope("find_files", {
    cwd = root,
    prompt_title = "Project directories",
    find_command = { "fd", "--type", "d", "--hidden", "--exclude", ".git" },
    previewer = false,
    attach_mappings = function(buf)
      local actions = require "telescope.actions"
      actions.select_default:replace(function()
        local entry = require("telescope.actions.state").get_selected_entry()
        if entry then
          actions.close(buf)
          require("yazi").yazi(nil, vim.fs.joinpath(root, entry.value))
        end
      end)
      return true
    end,
  })
end)
map("pD", "Open project directory", function()
  require("yazi").yazi(nil, M.root())
end)
map("pt", "Toggle project tree", function()
  require("nvim-tree.api").tree.toggle { path = M.root() }
end)
map("pv", "Project Git status", function()
  require("neogit").open { cwd = M.root(), no_expand = true, kind = "auto" }
end)
map("pE", "Project diagnostics", function()
  local root = M.root()
  telescope("diagnostics", { cwd = root, root_dir = vim.fs.joinpath(root, "/") })
end)

local function files(root)
  local buffers = {}
  for _, buf in ipairs(api.nvim_list_bufs()) do
    local name = api.nvim_buf_get_name(buf)
    if
      vim.bo[buf].buflisted
      and vim.bo[buf].buftype == ""
      and name ~= ""
      and (not root or vim.fs.relpath(root, name))
    then
      buffers[buf] = name
    end
  end
  return buffers
end

map("pk", "Close unmodified project buffers", function()
  local root = M.root()
  local targets = files(root)
  if fn.confirm("Close unmodified file buffers under " .. root .. "?", "&Cancel\n&Close", 1) ~= 2 then
    return
  end
  for buf, name in pairs(targets) do
    if
      api.nvim_buf_is_valid(buf)
      and api.nvim_buf_get_name(buf) == name
      and vim.bo[buf].buftype == ""
      and not vim.bo[buf].modified
    then
      local ok, err = pcall(api.nvim_buf_delete, buf, { force = false })
      if not ok then
        warn(err)
      end
    end
  end
end)
map("p!", "Run shell command in project", function()
  local root = M.root()
  vim.ui.input({ prompt = root .. " $ " }, function(command)
    if not command or vim.trim(command) == "" then
      return
    end
    vim.cmd "botright new"
    if fn.jobstart(command, { cwd = root, term = true }) > 0 then
      vim.cmd.startinsert()
    else
      warn("Failed to start command in " .. root)
    end
  end)
end)

-- Read one history stream instead of spawning git log for each tracked file.
local function recent_files(root, listing, history)
  local times, paths = {}, {}
  local stamp, header = nil, true
  for token in vim.gsplit(history, "\0", { plain = true }) do
    if token == "" then
      header = true
    elseif header then
      stamp, header = tonumber(token), false
    else
      local path = token:gsub("^\n", "")
      times[path] = times[path] or stamp
    end
  end
  for entry in listing:gmatch "[^%z]+" do
    local path = entry:sub(3)
    local stat = vim.uv.fs_stat(vim.fs.joinpath(root, path))
    if stat and stat.type == "file" then
      if entry:sub(1, 1) == "?" or not times[path] then
        times[path] = stat.mtime.sec
      end
      table.insert(paths, path)
    end
  end
  table.sort(paths, function(a, b)
    return times[a] > times[b] or (times[a] == times[b] and a < b)
  end)
  local opts = { cwd = root, prompt_title = "Recent Git files" }
  local config = require("telescope.config").values
  require("telescope.pickers")
    .new(opts, {
      finder = require("telescope.finders").new_table {
        results = paths,
        entry_maker = require("telescope.make_entry").gen_from_file(opts),
      },
      sorter = config.file_sorter(opts),
      previewer = config.file_previewer(opts),
    })
    :find()
end

map("pg", "Recent Git files", function()
  local root = M.root()
  vim.system(
    { "git", "ls-files", "-t", "-z", "--cached", "--others", "--exclude-standard" },
    { cwd = root },
    vim.schedule_wrap(function(list)
      if list.code ~= 0 then
        return warn(list.stderr)
      end
      if list.stdout == "" then
        return warn "No project files found"
      end
      vim.system(
        { "git", "log", "--relative", "--format=%x00%ct", "--name-only", "-z", "--no-renames", "--", "." },
        { cwd = root },
        vim.schedule_wrap(function(log)
          if log.code ~= 0 then
            warn("Using file modification times. " .. log.stderr)
          end
          recent_files(root, list.stdout, log.stdout or "")
        end)
      )
    end)
  )
end)

-- Read the live selection, including reversed, linewise and block selections, without yanking.
function M.term()
  local mode = fn.mode()
  if mode == "n" then
    return fn.expand "<cword>"
  end
  local lines = fn.getregion(fn.getpos "v", fn.getpos ".", { type = mode, exclusive = vim.o.selection == "exclusive" })
  vim.cmd.normal { "\27", bang = true }
  return table.concat(lines, "\n")
end

local function search(scope, seeded)
  local term = seeded and M.term() or nil
  if term == "" then
    return warn "No word or selection to search for"
  end
  if scope == "buffer" then
    -- Telescope's prompt accepts only one line. Use literal Vim search for a span.
    if term:find "\n" then
      local pattern = "\\V" .. fn.escape(term, "\\"):gsub("\n", "\\n")
      fn.setreg("/", pattern)
      fn.search(pattern, "w")
      vim.v.hlsearch = 1
      return
    end
    return telescope("current_buffer_fuzzy_find", { default_text = term })
  end
  local opts = { search = term }
  if term and term:find "\n" then
    opts.additional_args = { "--multiline" }
  end
  local function grep(cwd)
    opts.cwd = cwd
    telescope(term and "grep_string" or "live_grep", opts)
  end
  if scope == "directory" then
    vim.ui.input({ prompt = "Search directory: ", default = M.dir() .. "/", completion = "dir" }, function(dir)
      if not dir or dir == "" then
        return
      end
      dir = vim.fs.abspath(vim.fs.normalize(dir))
      if fn.isdirectory(dir) == 0 then
        return warn("Not a directory: " .. dir)
      end
      grep(dir)
    end)
    return
  end
  if scope == "open files" then
    opts.search_dirs = vim.tbl_filter(function(path)
      return fn.filereadable(path) == 1
    end, vim.tbl_values(files()))
    if #opts.search_dirs == 0 then
      return warn "No readable files open"
    end
  end
  grep(M.root())
end

local function searches(keys, scope, seeded)
  for _, key in ipairs(keys) do
    map(key, (seeded and "Search word or selection in " or "Search ") .. scope, function()
      search(scope, seeded)
    end, seeded)
  end
end
searches({ "s*", "sS" }, "buffer", true)
searches({ "sp", "srp" }, "project")
searches({ "sP", "srP" }, "project", true)
searches({ "sb", "srb" }, "open files")
searches({ "sB" }, "open files", true)
searches({ "sd" }, "directory")
searches({ "sD" }, "directory", true)

return M
