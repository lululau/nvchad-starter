local api = vim.api
local group = api.nvim_create_augroup("SpaceLocalKeys", { clear = true })

local function format()
  -- Conform reads the active visual selection before leaving Visual mode.
  if vim.fn.mode() == "\22" then
    vim.notify("Select characters or lines to format a range", vim.log.levels.WARN)
    return
  end
  require("conform").format { lsp_format = "fallback" }
end

api.nvim_create_autocmd("LspAttach", {
  group = group,
  callback = function(event)
    local buf = event.buf
    local lsp = vim.lsp.buf
    local function map(key, rhs, desc, mode)
      vim.keymap.set(mode or "n", "," .. key, rhs, { buffer = buf, desc = "LSP " .. desc })
    end

    map("gd", lsp.definition, "Go to definition")
    map("gD", function()
      vim.cmd.split()
      lsp.definition()
    end, "Open definition in a split")
    map("gr", function()
      require("telescope.builtin").lsp_references()
    end, "Find references")
    map("gi", lsp.implementation, "Go to implementation")
    map("gt", lsp.type_definition, "Go to type definition")
    map("gb", "<C-o>", "Jump back")
    map("gs", function()
      require("telescope.builtin").lsp_workspace_symbols()
    end, "Find workspace symbols")
    map("hh", lsp.hover, "Hover documentation")
    map("aa", lsp.code_action, "Code action", { "n", "x" })
    map("rr", lsp.rename, "Rename symbol")
    map("=b", format, "Format buffer")
    map("=r", format, "Format selection", "x")
    map("br", vim.fn.exists ":lsp" == 2 and "<cmd>lsp restart<CR>" or "<cmd>LspRestart<CR>", "Restart")
    map("wa", lsp.add_workspace_folder, "Add workspace folder")
    map("wr", lsp.remove_workspace_folder, "Remove workspace folder")
    map("wl", function()
      vim.print(lsp.list_workspace_folders())
    end, "List workspace folders")

    -- NvChad can register its own LspAttach callback after this one.
    vim.schedule(function()
      if api.nvim_buf_is_valid(buf) then
        for _, key in ipairs { "wa", "wr", "wl" } do
          pcall(vim.keymap.del, "n", "<leader>" .. key, { buffer = buf })
        end
      end
    end)
  end,
})

-- org.nvim's FileType plugin installs these buffer-locally and removes
-- them on filetype changes. Keep each action's native modes and aliases.
local org = require "org.config"
local maps = org.opts.mappings.org
maps.deadline = "<prefix>D" -- leave <leader>od... for directory shortcuts
for action, key in pairs {
  context_action = ",,",
  agenda = ",a",
  capture = ",c",
  todo_select = ",TT",
  toggle_checkbox = ",Tc",
  schedule = ",ds",
  deadline = ",dd",
  insert_heading = ",ih",
  insert_subheading = ",is",
  insert_link = ",il",
  open_at_point = ",xo",
  copy_subtree = ",sy",
  cut_subtree = ",sd",
  paste_subtree = ",sp",
  move_subtree_down = ",sj",
  move_subtree_up = ",sk",
  refile = ",sr",
  archive_subtree = ",sA",
  clock_in = ",Ci",
  clock_out = ",Co",
  edit_special = ",'",
  babel_execute = ",be",
  babel_execute_subtree = ",bs",
  babel_execute_buffer = ",bb",
} do
  local aliases = org.lhs_list(maps[action])
  table.insert(aliases, key)
  maps[action] = aliases
end
