local api, fn = vim.api, vim.fn
local project = require "space.project"
local function bind(key, action, desc, modes)
  vim.keymap.set(modes or "n", "<leader>" .. key, action, { desc = desc })
end

local function file()
  local path = api.nvim_buf_get_name(0)
  if vim.bo.buftype == "" and path ~= "" then
    return path
  end
  vim.notify("No file associated with this buffer", vim.log.levels.WARN)
end

local function copy(value)
  fn.setreg("+", value)
  vim.notify("Copied " .. (value:match "^[^\n]*" or "") .. " to clipboard")
end

local paths = {
  y = { ":p", "file path" },
  d = { ":h", "directory" },
  n = { ":t", "file name" },
  N = { ":t:r", "file name without extension" },
  l = { ":p", "path and line" },
  c = { ":p", "path, line and column" },
  Y = { ":p", "relative path" },
  D = { ":h", "relative directory" },
  L = { ":p", "relative path and line" },
  C = { ":p", "relative path, line and column" },
}
for key, spec in pairs(paths) do
  bind("fy" .. key, function()
    local path = file()
    if not path then
      return
    end
    local value = fn.fnamemodify(path, spec[1])
    if key:match "[YDLC]" then
      value = vim.fs.relpath(project.root(), value) or value
    end
    if key:match "[lLcC]" then
      value = value .. ":" .. fn.line "."
    end
    if key:match "[cC]" then
      value = value .. ":" .. fn.charcol "."
    end
    copy(value)
  end, "Copy " .. spec[2])
end

bind("fya", function()
  local path = file()
  if not path then
    return
  end
  local mode = fn.mode()
  if mode == "n" then
    return copy("@" .. path)
  end
  local a, b = fn.getpos "v", fn.getpos "."
  local lines = fn.getregion(a, b, { type = mode, exclusive = vim.o.selection == "exclusive" })
  local first = math.min(a[2], b[2])
  copy(("%s 中的第 %d-%d 行:\n\n%s\n"):format(path, first, first + #lines - 1, table.concat(lines, "\n")))
  vim.cmd.normal { vim.keycode "<Esc>", bang = true }
end, "Copy file or selection for agent", { "n", "x" })

local function edit(path)
  vim.cmd("edit " .. fn.fnameescape(path))
end
bind("fed", function()
  edit(fn.stdpath "config" .. "/init.lua")
end, "Edit Neovim config")
bind("fei", function()
  edit(fn.stdpath "config" .. "/lua/myinit.lua")
end, "Edit personal initialization")
bind("fc", function()
  local buf = api.nvim_get_current_buf()
  vim.ui.input({ prompt = "Save as: ", completion = "file", default = project.dir() .. "/" }, function(path)
    if path and path ~= "" and buf == api.nvim_get_current_buf() then
      vim.cmd("saveas " .. fn.fnameescape(fn.fnamemodify(path, ":p")))
    end
  end)
end, "Save as")

local function saved_file()
  local path = file()
  if not path then
    return
  end
  if vim.bo.modified or fn.filereadable(path) == 0 then
    vim.notify("Save this file first", vim.log.levels.WARN)
    return
  end
  return path
end
bind("fR", function()
  local from = saved_file()
  if not from then
    return
  end
  local buf = api.nvim_get_current_buf()
  vim.ui.input({ prompt = "Rename to: ", default = from, completion = "file" }, function(path)
    if not path or path == "" or buf ~= api.nvim_get_current_buf() or saved_file() ~= from then
      return
    end
    local to = vim.fs.normalize(fn.fnamemodify(path, ":p"))
    if from == to then
      return
    end
    if vim.uv.fs_lstat(to) or fn.bufexists(to) == 1 then
      return vim.notify("Destination already exists: " .. to, vim.log.levels.WARN)
    end
    require("snacks.rename").rename_file { from = from, to = to }
  end)
end, "Rename file")

local function delete_file(confirm)
  local path = saved_file()
  if not path then
    return
  end
  if confirm and fn.confirm("Delete " .. path .. "?", "&Delete\n&Cancel", 2) ~= 1 then
    return
  end
  local ok, err = vim.uv.fs_unlink(path)
  if not ok then
    return vim.notify(err, vim.log.levels.ERROR)
  end
  vim.cmd.bdelete()
end
bind("fd", function()
  delete_file(true)
end, "Delete file with confirmation")
bind("fD", function()
  delete_file(false)
end, "Delete saved file without confirmation")
bind("fo", function()
  local path = file()
  if path then
    vim.ui.open(path)
  end
end, "Open with default application")
if fn.has "mac" == 1 then
  bind("f.", function()
    vim.system { "open", project.dir() }
  end, "Open directory in Finder")
  bind("bf", function()
    local path = file()
    if path then
      vim.system { "open", "-R", path }
    end
  end, "Reveal file in Finder")
  bind("fa", function()
    local path = file()
    if path then
      vim.system {
        "osascript",
        "-e",
        "on run argv",
        "-e",
        'tell application id "com.runningwithcrayons.Alfred" to browse (item 1 of argv)',
        "-e",
        "end run",
        path,
      }
    end
  end, "Browse file in Alfred")
end

for key, name in pairs { ps = "snippets.rb", ops = "snippets.rb", oph = "requests.http", opo = "snippets.org" } do
  bind(key, function()
    local path = vim.fs.joinpath(project.root(), "tmp", name)
    if fn.filereadable(path) == 0 then
      return vim.notify("File not found: " .. path, vim.log.levels.WARN)
    end
    edit(path)
  end, "Open project tmp/" .. name)
end
bind("ofs", function()
  local dir = fn.expand "~/Documents/materials/scratches"
  fn.mkdir(dir, "p")
  local path = dir .. os.date "/scratch-%Y%m%d-%H%M%S.txt"
  local fd, err = vim.uv.fs_open(path, "wx", 384)
  if not fd then
    return vim.notify(err, vim.log.levels.ERROR)
  end
  local text = table.concat(api.nvim_buf_get_lines(0, 0, -1, false), "\n") .. "\n"
  local written, failure = vim.uv.fs_write(fd, text, 0)
  vim.uv.fs_close(fd)
  if written ~= #text then
    return vim.notify(failure or "Incomplete scratch copy", vim.log.levels.ERROR)
  end
  vim.notify("Saved " .. path)
end, "Save a timestamped scratch copy")

vim.keymap.set("n", "<D-b>", "<leader>pb", { remap = true, desc = "Project buffers" })
vim.keymap.set("n", "<D-B>", "<leader>bb", { remap = true, desc = "All buffers" })
