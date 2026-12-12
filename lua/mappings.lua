require "nvchad.mappings"

local map = vim.keymap.set

map("i", "<D-S-i>", "<ESC>", { desc = "Enter Normal mode" })
map("v", "<D-q>", "<ESC>", { desc = "Enter normal mode" })
map("v", ">", ">gv", { desc = "indent" })
map("v", "<", "<gv", { desc = "indent" })
map("v", "<C-z>", "<esc>", { desc = "Escape to normal mode" })
map("n", "<D-q>", "i", { desc = "Enter insert mode" })
map("n", "<Esc>", ":noh <CR>", { desc = "Clear highlights" })
map("n", "<leader>tc", function()
  -- Check if copilot client is available and attached to current buffer
  local ok, copilot_client = pcall(require, "copilot.client")
  if not ok then
    vim.notify("Copilot not available", vim.log.levels.ERROR)
    return
  end

  local is_attached = copilot_client.buf_is_attached(0)

  -- Toggle the state
  local ok, copilot_cmd = pcall(require, "copilot.command")
  if not ok then
    vim.notify("Copilot command not available", vim.log.levels.ERROR)
    return
  end

  copilot_cmd.toggle()

  -- Show status feedback
  local new_state = copilot_client.buf_is_attached(0)
  if new_state then
    if not is_attached then
      vim.notify(" 🤖 Copilot Enabled", vim.log.levels.INFO)
    end
  else
    if is_attached then
      vim.notify(" ⏸️ Copilot Disabled", vim.log.levels.INFO)
    end
  end
end, { desc = "Toggle Copilot Completion with Status" })
map("n", "<leader>tl", "<cmd> set wrap! <CR>", { desc = "Toggle line wrap (truncate lines)" })
map("n", "<leader>bm", ":messages <CR>", { desc = "Show messages" })
map("n", "<leader>by", function()
  vim.fn.setreg("+", vim.fn.execute("messages"))
  vim.notify("Messages copied to clipboard")
end, { desc = "Copy :messages to clipboard" })
map("n", "<leader>bR", "<cmd>confirm edit<CR>", { desc = "Revert buffer" })
map("n", "<leader>hc", "<cmd> NvCheatsheet <CR>", { desc = "Mapping cheatsheet" })
map("n", "<leader>qq", "<cmd>confirm qall<CR>", { desc = "Quit all (confirm changes)" })
map("n", "<leader>qr", "<cmd>silent! wall | restart<CR>", { desc = "Restart (save all, restore session)" })
map("n", "<leader>qR", "<cmd>restart! +qall!<CR>", { desc = "Restart (force, discard all)" })
map("n", "<leader>bh", "<cmd> Nvdash<CR>", { desc = "Open Dashboard" })
map("n", "<leader>en", "<cmd> lua vim.diagnostic.goto_next()<CR>", { desc = "Next Error" })
map("n", "<leader>ep", "<cmd> lua vim.diagnostic.goto_prev()<CR>", { desc = "previous Error" })
map("n", "]e", "<cmd> lua vim.diagnostic.goto_next()<CR>", { desc = "Next Error" })
map("n", "[e", "<cmd> lua vim.diagnostic.goto_prev()<CR>", { desc = "previous Error" })
map("n", "<leader>el", "<cmd> Telescope diagnostics<CR>", { desc = "All Errors" })
map("n", "<leader>fW", "<cmd> w !sudo tee % > /dev/null<CR>", { desc = "Write as root" })
-- map("n", "<leader>ac", "<cmd> ChatGPT<CR>", { desc = "Open ChatGPT", silent = true})
map("n", "<leader>'", function() require("nvterm.terminal").toggle "horizontal" end, { desc = "Open terminal" })
map("n", "<D-'>", function() require("nvterm.terminal").toggle "horizontal" end, { desc = "Open terminal" })
map("n", "<A-'>", function() require("nvterm.terminal").toggle "horizontal" end, { desc = "Open terminal" })
map("n", "<leader>rr", function() vim.lsp.buf.rename() end, { desc = "LSP refactor -> rename", nowait = true, silent = true})
map("n", "<leader>=", function() vim.lsp.buf.format { async = true } end, { desc = "LSP formatting"})
map("n", "<C-x><C-s>", "<ESC>:w<CR>", { desc = "Save" })
map("n", "<c-x><c-z>", "<C-z>", { desc = "Let vim go background" })
map("n", "<C-z>", "i", { desc = "Enter insert mode" })
map("n", "<C-a>", "^", { desc = "Move to first character" })
map("n", "<D-w>", ":call Close_win_or_buf()<CR>", { desc = "Close window", silent = true})
map("n", "<C-x>@sw", ":call Close_win_or_buf()<CR>", { desc = "Close window", silent = true})
map("n", "<C-CR>", function() vim.lsp.buf.definition() end, { desc = "LSP definition"})
map({"n", "i"}, "<S-CR>", function() require('telescope.builtin').lsp_references() end, { desc = "LSP references"})
map("n", "<c-x><c-o><c-e>", function() vim.lsp.buf.definition() end, { desc = "LSP definition"})
map("n", "<c-x><c-o><c-a>", function() vim.lsp.buf.declaration() end, { desc = "LSP declaration"})
map({"n", "i"}, "<c-x><c-o><c-b>", function() require('telescope.builtin').lsp_references() end, { desc = "LSP references"})
map("n", "<C-x>@sg", function() require("neogit").open({kind = "auto"}) end, { desc = "Open Neogit", silent = true})
map("n", "<leader>?", function() require('telescope.builtin').keymaps() end, { desc = "Show Keymaps"})
-- Sidekick NES: override NvChad's default <Tab> (buffer goto next)
vim.keymap.set("n", "<Tab>", function()
  if not require("sidekick").nes_jump_or_apply() then
    -- fallback: NvChad's original buffer next
    require("nvchad.tabufline").next()
  end
end, { desc = "NES Jump/Apply or Buffer Next" })
map("i", "<D-q>", "<ESC>", { desc = "Enter normal mode" })
map("i", "<C-k>", "<End>", { desc = "Move to end of line" })
map("i", "<C-x><C-s>", "<C-o>:w<CR>", { desc = "Save" })
map("i", "<C-n>", "<C-j>", { desc = "Move to next line" })
map("i", "<C-p>", "<C-k>", { desc = "Move to previous line" })
map("i", "<C-z>", "<esc>l", { desc = "Escape to normal mode" })
map("i", "<C-a>", "<C-o>^", { desc = "Move to first character" })
map("i", "<C-e>", "<C-o>A", { desc = "Move to end of line" })
map("i", "<C-f>", "<Right>", { desc = "Move to right" })
map("i", "<C-b>", "<Left>", { desc = "Move to left" })
map("i", "<C-d>", "<Del>", { desc = "Delete character" })
map("i", "<A-f>", "<C-o>e", { desc = "Move to next word" })
map("i", "<A-b>", "<C-o>b", { desc = "Move to previous word" })
map("i", "<A-<>", "<C-o>gg<C-o>0", { desc = "Move to first line" })
map("i", "<A->>", "<C-o>G<C-o>$", { desc = "Move to last line" })
map("i", "<A-bs>", "<ESC><ESC>caw", { desc = "Delete word" })
map("i", "<A-tab>", "<C-o>:b#<CR>", { desc = "Switch to previous buffer" })
map("v", "<A-tab>", "<esc>:b#<CR>", { desc = "Switch to previous buffer" })
map("n", "<A-tab>", ":b#<CR>", { desc = "Switch to previous buffer" })
map("i", "<D-w>", "<C-o>:call Close_win_or_buf()<CR>", { desc = "Close window", silent = true})
map("i", "<C-x>@sw", "<C-o>:call Close_win_or_buf()<CR>", { desc = "Close window", silent = true})
map("i", "<C-CR>", function() vim.lsp.buf.definition() end, { desc = "LSP definition" })
map("i", "<c-x><c-o><c-e>", function() vim.lsp.buf.definition() end, { desc = "LSP definition" })
map("i", "<c-x><c-o><c-a>", function() vim.lsp.buf.declaration() end, { desc = "LSP declaration" })
map("c", "<D-q>", "<ESC>", { desc = "Enter normal mode" })
map("c", "<C-n>", "<C-j>", { desc = "Move to next line" })
map("c", "<C-p>", "<C-k>", { desc = "Move to previous line" })
map("c", "<A-f>", "<S-Right>", { desc = "Move to right" })
map("c", "<A-b>", "<S-Left>", { desc = "Move to left" })
map("c", "<A-bs>", "cw", { desc = "Delete word" })
map("c", "<C-b>", "<Left>", { desc = "Move to left" })
map("c", "<C-f>", "<Right>", { desc = "Move to right" })
map("c", "<C-a>", "<C-b>", { desc = "Move to left" })
map("c", "<C-p>", "<Up>", { desc = "Move to previous line" })
map("c", "<C-n>", "<Down>", { desc = "Move to next line" })
map("s", "<C-x><C-s>", "<C-o>:w<CR>", { desc = "Save" })
map("t", "<D-'>", function() require("nvterm.terminal").toggle "horizontal" end, { desc = "Toggle terminal" })
map("t", "<A-'>", function() require("nvterm.terminal").toggle "horizontal" end, { desc = "Toggle terminal" })
map("t", "<A-h>", "<C-\\><C-n><C-w>h", { desc = "Move to left window" })
map("t", "<A-j>", "<C-\\><C-n><C-w>j", { desc = "Move to down window" })
map("t", "<A-k>", "<C-\\><C-n><C-w>k", { desc = "Move to up window" })
map("t", "<A-l>", "<C-\\><C-n><C-w>l", { desc = "Move to right window" })
map({"n", "v", "i"}, "<F1>", '<cmd> exec "NvimTreeToggle " . getcwd()<CR>', { desc = "Toggle file explorer", silent = true, nowait = true })
map({"n", "v", "i"}, "<C-c>", "<ESC>", { desc = "ESC" })
map({"n", "v", "i"}, "<C-x><C-x>", "<ESC>:qa!<CR>", { desc = "Force quit all" })
map({"n", "v", "i"}, "<C-x><C-s>", "<ESC>:w<CR>", { desc = "Save" })
map({"n", "v", "i"}, "<A-w>", "<C-w>", { desc = "Move to previous window" })
map({"n", "v", "i"}, "<C-x><C-c>", "<ESC>:qa<CR>", { desc = "Quit all" })
map("n", "<D-s>", ":w<CR>", { desc = "save", nowait = true })
map("i", "<D-s>", "<C-o>:w<CR>", { desc = "save", nowait = true })
map("n", "<D-c><D-c>", '"+yy', { desc = "copy line", nowait = true })
map("n", "<D-c>p", '"+yip', { desc = "copy paragraph", nowait = true })
map("n", "<D-v>", '"+P', { desc = "paste normal mode", nowait = true })
map("v", "<D-c>", '"+y', { desc = "copy", nowait = true })
map("v", "<D-v>", '"+P', { desc = "paste visual mode", nowait = true })
map("c", "<D-v>", "<C-R>+", { desc = "paste command mode", nowait = true })
map("i", "<D-v>", "<C-o>\"+P", { desc = "paste insert mode", nowait = true })
map("n", "<leader>ff", function()
   require'telescope.builtin'.find_files({find_command = {'rg', '--files', '--hidden', '-g', '!.git', '-g', '!.github', '-g', '!node_modules' }, cwd = vim.fn.expand('%:p:h')})
end, { desc = "Find files", nowait = true, silent = true })
map("n", "<D-f>", function()
   require'telescope.builtin'.find_files({find_command = {'rg', '--files', '--hidden', '-g', '!.git', '-g', '!.github', '-g', '!node_modules' }, cwd = vim.fn.expand('%:p:h')})
end, { desc = "Find files", nowait = true, silent = true })
map("n", "<C-x>@sf", function()
   require'telescope.builtin'.find_files({find_command = {'rg', '--files', '--hidden', '-g', '!.git', '-g', '!.github', '-g', '!node_modules' }, cwd = vim.fn.expand('%:p:h')})
end, { desc = "Find files", nowait = true, silent = true })
map("n", "<C-x><C-f>", function()
   require'telescope.builtin'.find_files({find_command = {'rg', '--files', '--hidden', '-g', '!.git', '-g', '!.github', '-g', '!node_modules' }, cwd = vim.fn.expand('%:p:h')})
end, { desc = "Find files", nowait = true, silent = true })
map("n", "<leader>pf", function()
   require'telescope.builtin'.find_files({find_command = {'rg', '--files', '--hidden', '-g', '!.git', '-g', '!.github', '-g', '!node_modules' }})
end, { desc = "Find all", nowait = true, silent = true })
map("n", "<D-o>", function()
   require'telescope.builtin'.find_files({find_command = {'rg', '--files', '--hidden', '-g', '!.git', '-g', '!.github', '-g', '!node_modules' }})
end, { desc = "Find all", nowait = true, silent = true })
map("n", "<C-x>@so", function()
   require'telescope.builtin'.find_files({find_command = {'rg', '--files', '--hidden', '-g', '!.git', '-g', '!.github', '-g', '!node_modules' }})
end, { desc = "Find all", nowait = true, silent = true })
map("n", "<leader>/", "<cmd> Telescope live_grep <CR>", { desc = "Live grep" , nowait = true, silent = true })
map("n", "<leader>*", "<cmd> Telescope grep_string <CR>", { desc = "Grep string" , nowait = true, silent = true })
map("n", "<leader>bb", "<cmd> Telescope buffers <CR>", { desc = "Find buffers" , nowait = true, silent = true })
map("n", "<C-x>@sb", "<cmd> Telescope buffers <CR>", { desc = "Find buffers" , nowait = true, silent = true })
map("n", "<C-x><C-b>", "<cmd> Telescope buffers <CR>", { desc = "Find buffers" , nowait = true, silent = true })
map("n", "<leader>fh", "<cmd> Telescope help_tags <CR>", { desc = "Help page" , nowait = true, silent = true })
map("n", "<leader>fr", "<cmd> Telescope oldfiles <CR>", { desc = "Find oldfiles" , nowait = true, silent = true })
map("n", "<leader>ss", "<cmd> Telescope current_buffer_fuzzy_find <CR>", { desc = "Find in current buffer" , nowait = true, silent = true })
map("n", "<leader>gc", "<cmd> Telescope git_branches <CR>", { desc = "Git branches" , nowait = true, silent = true })
map("n", "<leader>gs", function() require("neogit").open({kind = "auto"}) end, { desc = "Git status" , nowait = true, silent = true })
map("n", "<D-g>", function() require("neogit").open({kind = "auto"}) end, { desc = "Git status" , nowait = true, silent = true })
map("n", "<leader>sl", "<cmd> Telescope resume <CR>", { desc = "Resume Telescope dialog" , nowait = true, silent = true })
map("n", "<leader>rl", "<cmd> Telescope resume <CR>", { desc = "Resume Telescope dialog" , nowait = true, silent = true })
map("n", "<leader>th", "<cmd> Telescope themes <CR>", { desc = "Nvchad themes" , nowait = true, silent = true })
map("n", "<leader>re", function() require("telescope.builtin").registers() end, { desc = "Show all registers" , nowait = true, silent = true })
map("n", "<leader>ji", "<cmd> Telescope lsp_document_symbols<CR>", { desc = "Jump to ctags outline", nowait = true, silent = true })
map("v", "<leader>*", "<cmd> Telescope grep_string <CR>", { desc = "Grep string" , nowait = true, silent = true })
map("n", "<leader><leader>", "<cmd> HopChar2<CR>", { desc = "Jump to char", silent = true, nowait = true})
map("n", "<leader>jl", "<cmd> HopLine<CR>", { desc = "Jump to char", silent = true, nowait = true})
map("n", "<D-l>", "<cmd> HopLine<CR>", { desc = "Jump to char", silent = true, nowait = true})
map("n", "<C-x>@sl", "<cmd> HopLine<CR>", { desc = "Jump to char", silent = true, nowait = true})
map("n", "<leader>x", "")
map("n", "<leader>b", "")


map({"n", "v"}, "<leader>xa#", "<cmd> Tabularize /#<CR>", { desc = "Align by #", silent = true, nowait = true })
map({"n", "v"}, "<leader>xa:", "<cmd> Tabularize /:<CR>", { desc = "Align by :", silent = true, nowait = true })
map({"n", "v"}, "<leader>xa=", "<cmd> Tabularize /=<CR>", { desc = "Align by =", silent = true, nowait = true })
map({"n", "v"}, "<leader>xa,", "<cmd> Tabularize /,<CR>", { desc = "Align by ,", silent = true, nowait = true })
map({"n", "v"}, "<leader>xa|", "<cmd> Tabularize /|<CR>", { desc = "Align by |", silent = true, nowait = true })
map({"n", "v"}, "<leader>xa:", "<cmd> Tabularize /:<CR>", { desc = "Align by :", silent = true, nowait = true })
map({"n", "v"}, "<leader>xa.", "<cmd> Tabularize /.<CR>", { desc = "Align by .", silent = true, nowait = true })
map({"n", "v"}, "<leader>xa;", "<cmd> Tabularize /;<CR>", { desc = "Align by ;", silent = true, nowait = true })
map({"n", "v"}, "<leader>xa-", "<cmd> Tabularize /-<CR>", { desc = "Align by -", silent = true, nowait = true })
map({"n", "v"}, "<leader>xa_", "<cmd> Tabularize /_<CR>", { desc = "Align by _", silent = true, nowait = true })
map({"n", "v"}, "<leader>xa+", "<cmd> Tabularize /+<CR>", { desc = "Align by +", silent = true, nowait = true })
map({"n", "v"}, "<leader>xa*", "<cmd> Tabularize /*<CR>", { desc = "Align by *", silent = true, nowait = true })
map({"n", "v"}, "<leader>xa/", "<cmd> Tabularize //\\zs<CR>", { desc = "Align by /", silent = true, nowait = true })
map({"n", "v"}, "<leader>xa ", "<cmd> Tabularize /\\s\\ze\\S/l0<CR>", { desc = "Align by space", silent = true, nowait = true })
map({"n", "v"}, "<leader>xa\\", "<cmd> Tabularize /\\\\<CR>", { desc = "Align by \\", silent = true, nowait = true })
vim.api.nvim_create_autocmd({"BufReadPost", "BufNewFile"}, {
                              pattern = "*",
                              callback = function()
                                if vim.bo.filetype ~= "org" and not vim.bo.readonly and vim.bo.modifiable and vim.bo.buftype == "" then
                                  map("n", "<cr>", "o<esc>", { desc = "Insert newline below", silent = true, nowait = false, buffer = true })
                                end
                              end,
})
map("n", "<M-x>", "<cmd>Telescope commands<cr>", { desc = "Show all commands", silent = true, nowait = false })
map("n", "<leader>ss", "<cmd>Telescope current_buffer_fuzzy_find<cr>", { desc = "search current buffer", silent = true, nowait = false })
map("n", "<D-a>", "ggVG", { desc = "Select all", silent = true, nowait = true })

local diagnostics_active = false
local toggle_diagnostics = function()
  diagnostics_active = not diagnostics_active
  if diagnostics_active then
    vim.diagnostic.show()
    vim.diagnostic.config({ virtual_text = false, signs = false, underline = false, update_in_insert = false })
  else
    vim.diagnostic.hide()
    vim.diagnostic.config({ virtual_text = true, signs = true, underline = true, update_in_insert = true })
  end
end

map('n', '<leader>ts', toggle_diagnostics, {desc = "Toggle Diagnostics", silent = true})
map({"n", "x", "o"}, "]h", function()
  local gs = require("gitsigns")
  gs.next_hunk()
end, { desc = "Next Hunk" })


map({"n", "x", "o"}, "[h", function()
  local gs = require("gitsigns")
  gs.prev_hunk()
end, { desc = "Prev Hunk" })

map({"n", "x", "o"}, "]c", function()
  local gs = require("gitsigns")
  gs.next_hunk()
end, { desc = "Next Hunk" })


map({"n", "x", "o"}, "[c", function()
  local gs = require("gitsigns")
  gs.prev_hunk()
end, { desc = "Prev Hunk" })

map("n", "<D-r><D-u>", "<cmd>Lazy sync<CR>", { desc = "Update packages (Lazy sync)" })

-- Close other ordinary buffers, leaving unsaved work intact.
local function close_all_other_buffers()
  local current = vim.api.nvim_get_current_buf()
  local targets = vim.tbl_filter(function(buf)
    return buf ~= current and vim.bo[buf].buflisted and vim.bo[buf].buftype == "" and not vim.bo[buf].modified
  end, vim.api.nvim_list_bufs())
  if #targets == 0 or vim.fn.confirm("Close " .. #targets .. " other unmodified buffers?", "&Close\n&Cancel", 2) ~= 1 then
    return
  end
  for _, buf in ipairs(targets) do
    if vim.api.nvim_buf_is_valid(buf) and not vim.bo[buf].modified then
      vim.api.nvim_buf_delete(buf, { unload = false })
    end
  end
end

map("n", "<C-x><C-k>", close_all_other_buffers, { desc = "Close other buffers" })
map("n", "<leader>b<C-d>", close_all_other_buffers, { desc = "Close other buffers" })

require "space.mappings"

if vim.o.readonly then
  map("n", "q", "<cmd> q! <CR>", { desc = "Force quit" })
end
