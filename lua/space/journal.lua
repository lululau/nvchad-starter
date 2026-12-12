local api = vim.api
local directory = vim.fn.expand "~/Documents/materials/journal"

local function open_today(split, status)
  local now = os.time()
  local date = os.date("%Y-%m-%d", now)
  local path = directory .. "/" .. date
  if split then
    vim.cmd.split()
  end
  -- Reuse an unsaved journal, including one already in the current window.
  if api.nvim_buf_get_name(0) ~= path then
    vim.cmd.edit(vim.fn.fnameescape(path))
  end
  if not status or api.nvim_buf_get_name(0) ~= path then
    return
  end
  if vim.bo.readonly or not vim.bo.modifiable or vim.bo.buftype ~= "" then
    vim.notify("Cannot add an entry to this journal buffer", vim.log.levels.WARN)
    return
  end

  local count = api.nvim_buf_line_count(0)
  local empty = count == 1 and api.nvim_buf_get_lines(0, 0, 1, false)[1] == ""
  local lines = {}
  if empty then
    table.insert(lines, "* " .. date)
  end
  table.insert(lines, "** " .. status .. os.date(" %H:%M ", now))
  table.insert(lines, os.date("SCHEDULED: <%Y-%m-%d %a %H:%M>", now))
  api.nvim_buf_set_lines(0, empty and 0 or count, count, true, lines)
  api.nvim_win_set_cursor(0, { api.nvim_buf_line_count(0) - 1, 0 })
  vim.cmd "normal! zv"
  vim.cmd "startinsert!"
end

local function map(key, rhs, desc, mode)
  vim.keymap.set(mode or "n", "<leader>ao" .. key, rhs, { desc = "Org " .. desc })
end

map("o", function()
  require("org").action "agenda"
end, "Agenda")
map("c", function()
  require("org").action "capture"
end, "Capture", { "n", "x" })
map("l", function()
  require("org").action "store_link"
end, "Store link", { "n", "x" })
map("jo", function()
  open_today(true)
end, "Open today's journal in a split")
map("jf", function()
  open_today(false)
end, "Open today's journal")
map("js", function()
  require("telescope.builtin").live_grep {
    cwd = directory,
    prompt_title = "Search journals",
    glob_pattern = "????-??-??",
  }
end, "Search journals")
map("jJ", function()
  open_today(false, "DONE")
end, "New journal entry")
map("jj", function()
  open_today(false, "TODO")
end, "New TODO journal entry")
