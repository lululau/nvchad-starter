local api, fn = vim.api, vim.fn
local function bind(key, action, desc)
  vim.keymap.set("n", "<leader>b" .. key, action, { desc = desc })
end

local closed = {}
api.nvim_create_autocmd("BufDelete", {
  group = api.nvim_create_augroup("SpaceClosedFiles", { clear = true }),
  callback = function(ev)
    local path = api.nvim_buf_get_name(ev.buf)
    if vim.bo[ev.buf].buftype == "" and fn.filereadable(path) == 1 then
      table.insert(closed, path)
      if #closed > 50 then
        table.remove(closed, 1)
      end
    end
  end,
})

local scratch
bind("s", function()
  if not scratch or not api.nvim_buf_is_valid(scratch) then
    scratch = api.nvim_create_buf(true, true)
    api.nvim_buf_set_name(scratch, "scratch://notes")
    vim.bo[scratch].bufhidden = "hide"
    vim.bo[scratch].filetype = "text"
  end
  api.nvim_set_current_buf(scratch)
end, "Switch to scratch buffer")

bind("u", function()
  while #closed > 0 do
    local path = table.remove(closed)
    if fn.filereadable(path) == 1 and fn.buflisted(path) == 0 then
      vim.cmd.edit(fn.fnameescape(path))
      return
    end
  end
  vim.notify "No recently closed files"
end, "Reopen last closed file")

local function delete_buffer(buf)
  if vim.bo[buf].buftype == "" then
    vim.cmd("confirm bdelete " .. buf)
  else
    vim.cmd("bdelete " .. buf)
  end
end
bind("k", function()
  require("telescope.builtin").buffers {
    prompt_title = "Close buffer",
    attach_mappings = function(prompt)
      local actions = require "telescope.actions"
      actions.select_default:replace(function()
        local entry = require("telescope.actions.state").get_selected_entry()
        actions.close(prompt)
        if entry then
          delete_buffer(entry.bufnr)
        end
      end)
      return true
    end,
  }
end, "Choose buffer to close")

local function close_both()
  local win, buf = api.nvim_get_current_win(), api.nvim_get_current_buf()
  delete_buffer(buf)
  -- :bdelete usually closes the split itself. Never close a replacement window.
  if fn.buflisted(buf) == 0 and api.nvim_win_is_valid(win) and fn.winnr "$" > 1 then
    api.nvim_win_close(win, false)
  end
end
bind("x", close_both, "Close buffer and window")
vim.keymap.set({ "n", "i" }, "<D-S-w>", close_both, { desc = "Close buffer and window" })
vim.keymap.set("n", "<leader><Tab>", "<cmd>buffer #<CR>", { desc = "Alternate buffer" })
bind("n", "<cmd>bnext<CR>", "Next buffer")
bind("p", "<cmd>bprevious<CR>", "Previous buffer")
bind("d", function()
  delete_buffer(api.nvim_get_current_buf())
end, "Close current buffer")
bind("Y", "<cmd>%yank +<CR>", "Copy buffer to clipboard")
bind("P", function()
  local lines = fn.getreg("+", 1, true)
  if #lines > 0 then
    api.nvim_buf_set_lines(0, 0, -1, false, lines)
  end
end, "Replace buffer from clipboard")
bind("e", function()
  if fn.confirm("Erase buffer contents?", "&Erase\n&Cancel", 2) == 1 then
    api.nvim_buf_set_lines(0, 0, -1, false, {})
  end
end, "Erase buffer")
bind("w", function()
  if vim.bo.buftype ~= "" then
    return
  end
  local lock = not vim.bo.readonly and vim.bo.modifiable
  vim.bo.readonly, vim.bo.modifiable = lock, not lock
end, "Toggle read-only mode")
