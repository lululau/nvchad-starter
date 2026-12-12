-- Loaded after nvchad.mappings, so the Spacemacs prefixes win over defaults.
local map = vim.keymap.set
local function leader(key, rhs, desc)
  map("n", "<leader>" .. key, rhs, { desc = desc, silent = true })
end

local function move_default(from, to)
  local old = vim.fn.maparg("<leader>" .. from, "n", false, true)
  if old.lhs then
    leader(to, old.callback or old.rhs, old.desc)
    vim.keymap.del("n", "<leader>" .. from)
  end
end
move_default("wk", "hk")
move_default("wK", "hK")
move_default("h", "ht")

for key, name in pairs { h = "left", j = "down", k = "up", l = "right" } do
  local switch = "<cmd>wincmd " .. key .. "<CR>"
  local move = "<cmd>wincmd " .. key:upper() .. "<CR>"
  leader("w" .. key, switch, "Focus window " .. name)
  leader("w" .. key:upper(), move, "Move window " .. name)
  leader("wx" .. key, function()
    local win = vim.fn.win_getid(vim.fn.winnr(key))
    if win ~= 0 and win ~= vim.api.nvim_get_current_win() then
      vim.api.nvim_win_close(win, false)
    end
  end, "Close window " .. name)
  map({ "n", "i" }, "<A-" .. key .. ">", switch, { desc = "Focus window " .. name })
  map("x", "<A-" .. key .. ">", "<Esc>" .. switch, { desc = "Focus window " .. name })
  -- Alt-J/K are reserved for adding cursors with vim-visual-multi.
  if key == "h" or key == "l" then
    map("n", "<A-" .. key:upper() .. ">", move, { desc = "Move window " .. name })
  end
end

local function zoom()
  require("snacks.zen").zoom()
end
leader("wm", zoom, "Toggle window zoom")
leader("wd", "<cmd>close<CR>", "Close window")
leader("w=", "<C-w>=", "Balance windows")
leader("ww", "<C-w>w", "Next window")
leader("w<Tab>", "<C-w>p", "Previous window")
for _, key in ipairs { "s", "-", "S", "v", "/", "V", "|" } do
  local horizontal = key == "s" or key == "S" or key == "-"
  local focus = key == "S" or key == "V" or key == "|"
  local split = horizontal and "belowright split" or "belowright vsplit"
  leader("w" .. key, function()
    local original = vim.api.nvim_get_current_win()
    vim.cmd(split)
    if not focus then
      vim.api.nvim_set_current_win(original)
    end
  end, (horizontal and "Split below" or "Split right") .. (focus and " and focus" or ""))
end

leader("fs", "<cmd>write<CR>", "Save file")
leader("ft", "<cmd>NvimTreeToggle<CR>", "Toggle file tree")
leader("fj", function()
  require("yazi").yazi()
end, "Reveal file in Yazi")
leader(":", "<cmd>Telescope commands<CR>", "Run command")
map("n", "<leader>;", "gcc", { remap = true, desc = "Toggle line comment" })
map("x", "<leader>;", "gc", { remap = true, desc = "Toggle selection comment" })
leader("jw", "<cmd>HopWord<CR>", "Jump to word")
leader("ja", "<cmd>HopChar1CurrentLine<CR>", "Jump to character on line")
leader("jj", "<cmd>HopChar1<CR>", "Jump to character")
leader("jc", "`.", "Jump to last change")
map({ "n", "x" }, "<leader>j=", "<leader>fm", { remap = true, desc = "Format buffer or selection" })
leader("sc", "<cmd>nohlsearch<CR>", "Clear search highlight")
leader("ex", function()
  vim.diagnostic.open_float { scope = "cursor" }
end, "Explain diagnostic")
leader("pT", "<cmd>Telescope terms<CR>", "Pick hidden terminal")
map("n", "<leader>fb", "<leader>ml", { remap = true, desc = "List bookmarks" })
leader("om", function()
  require("lazy").load { plugins = { "vim-visual-multi" } }
  if vim.fn.VMInfos().total then
    vim.fn["vm#reset"]()
  else
    vim.fn["vm#commands#add_cursor_at_pos"](0)
  end
end, "Toggle multiple cursors")

-- Use <Cmd> in Insert mode to avoid feeding normal-mode motions as text.
for _, dir in ipairs { "j", "k" } do
  map({ "n", "x" }, "<D-" .. dir .. ">", "10" .. dir, { desc = "Move ten lines" })
  map("i", "<D-" .. dir .. ">", "<C-o>10" .. dir, { desc = "Move ten lines" })
end
local function mac(key, action, desc)
  map({ "n", "i" }, "<D-" .. key .. ">", action, { desc = desc })
end
mac("S-CR", zoom, "Toggle window zoom")
mac("t", "<cmd>belowright vsplit<CR>", "Split right and focus")
mac("T", "<cmd>belowright split<CR>", "Split below and focus")
mac("[", "<cmd>bprevious<CR>", "Previous buffer")
mac("]", "<cmd>bnext<CR>", "Next buffer")
mac("n", "<cmd>new<CR>", "New buffer in split")
mac("N", "<cmd>enew<CR>", "New buffer")
mac("R", "<cmd>confirm edit<CR>", "Reload file")
mac("BS", "<cmd>normal! dd<CR>", "Delete line")
mac("V", '<cmd>normal! "+]p<CR>', "Paste with adjusted indentation")
mac("CR", function()
  if #vim.lsp.get_clients { bufnr = 0, method = "textDocument/definition" } > 0 then
    vim.cmd.vsplit()
    vim.lsp.buf.definition()
  end
end, "Definition in another window")
map("n", "<F12>", function()
  if #vim.lsp.get_clients { bufnr = 0, method = "textDocument/documentSymbol" } > 0 then
    require("telescope.builtin").lsp_document_symbols()
  else
    require("lazy").load { plugins = { "telescope-ctags-outline.nvim" } }
    require("telescope").extensions.ctags_outline.outline()
  end
end, { desc = "Document outline" })

require "space.buffers"
require "space.project"
require "space.files"
require "space.git"
require "space.text"
require "space.journal"
