local api, fn = vim.api, vim.fn
local both = { "n", "x" }
local function map(mode, key, rhs, desc)
  vim.keymap.set(mode, "<leader>" .. key, rhs, { desc = desc, silent = true })
end

-- getregionpos returns inclusive byte offsets, including the last byte of a multibyte character.
local function selection()
  local mode = fn.mode()
  local start, finish = fn.getpos "v", fn.getpos "."
  local opts = { type = mode, exclusive = vim.o.selection == "exclusive" }
  local spans = fn.getregionpos(start, finish, opts)
  local lines = fn.getregion(start, finish, opts)
  vim.cmd.normal { vim.keycode "<Esc>", bang = true }
  return spans, lines, mode
end

local function range()
  if fn.mode() == "n" then
    return 1, fn.line "$"
  end
  local spans = selection()
  return spans[1][1][2], spans[#spans][2][2]
end

local function edit_lines(key, desc, transform)
  map(both, key, function()
    local first, last = range()
    local lines = api.nvim_buf_get_lines(0, first - 1, last, false)
    api.nvim_buf_set_lines(0, first - 1, last, false, transform(lines))
  end, desc)
end

edit_lines("xle", "Remove blank lines", function(lines)
  return vim.tbl_filter(function(line)
    return line:find "%S" ~= nil
  end, lines)
end)
edit_lines("xlu", "Remove duplicate lines", function(lines)
  local seen = {}
  return vim.tbl_filter(function(line)
    if seen[line] then
      return false
    end
    seen[line] = true
    return true
  end, lines)
end)
edit_lines("xlr", "Shuffle lines", function(lines)
  for i = #lines, 2, -1 do
    local j = math.random(i)
    lines[i], lines[j] = lines[j], lines[i]
  end
  return lines
end)
for key, reverse in pairs { xls = false, xlS = true } do
  map(both, key, function()
    vim.cmd.sort { range = { range() }, bang = reverse }
  end, reverse and "Sort descending" or "Sort ascending")
end

map("n", "xld", "<cmd>copy .<CR>", "Duplicate line")
map("x", "xld", function()
  local spans, lines, mode = selection()
  local stop = spans[#spans][2]
  if mode == "V" then
    api.nvim_buf_set_lines(0, stop[2], stop[2], false, lines)
  elseif mode == "\022" then
    for i, span in ipairs(spans) do
      local row, col = span[2][2] - 1, span[2][3]
      api.nvim_buf_set_text(0, row, col, row, col, { lines[i] })
    end
  else
    api.nvim_buf_set_text(0, stop[2] - 1, stop[3], stop[2] - 1, stop[3], lines)
  end
end, "Duplicate selection")
for key, down in pairs { xJ = true, xK = false } do
  map(both, key, function()
    local visual = fn.mode() ~= "n"
    local first, last = fn.line ".", fn.line "."
    if visual then
      first, last = range()
    end
    if down and last == fn.line "$" or not down and first == 1 then
      return
    end
    vim.cmd.move { range = { first, last }, args = { tostring(down and last + 1 or first - 2) } }
    if visual then
      vim.cmd.normal { "gv", bang = true }
    end
  end, down and "Move lines down" or "Move lines up")
end
map("n", "xu", "guiw", "Lowercase word")
map("n", "xU", "gUiw", "Uppercase word")
map("x", "xu", "gu", "Lowercase selection")
map("x", "xU", "gU", "Uppercase selection")
map(both, "xc", "g<C-g>", "Count words and characters")
vim.keymap.set(both, "<leader>xo", "gx", { remap = true, desc = "Open link" })

for key, decode in pairs { xlbe = false, xlbd = true } do
  map("x", key, function()
    if fn.mode() == "\022" then
      return vim.notify("Select contiguous text for Base64", vim.log.levels.WARN)
    end
    local spans, lines = selection()
    local first, last = spans[1][1], spans[#spans][2]
    local text = table.concat(lines, "\n")
    if decode then
      text = text:gsub("%s", "")
    end
    local ok, result = pcall(decode and vim.base64.decode or vim.base64.encode, text)
    if not ok then
      return vim.notify("Invalid Base64", vim.log.levels.WARN)
    end
    api.nvim_buf_set_text(
      0,
      first[2] - 1,
      math.max(0, first[3] - 1),
      last[2] - 1,
      last[3],
      vim.split(result, "\n", { plain = true })
    )
  end, decode and "Decode Base64" or "Encode Base64")
end

local function timestamp()
  local now = os.time()
  local items = {}
  for _, fmt in ipairs {
    "%Y-%m-%d %H:%M:%S",
    "%Y-%m-%d",
    "%Y-%m-%d %I:%M:%S %p",
    "%X",
    "%H:%M:%S",
    "%I:%M:%S %p",
    "%s",
    "%d %B, %Y",
    "%Y-%m-%dT%H%M%S%z",
  } do
    table.insert(items, fmt == "%s" and tostring(now) or os.date(fmt, now))
  end
  vim.ui.select(items, { prompt = "Timestamp" }, function(item)
    if item then
      api.nvim_put({ item }, "c", false, true)
    end
  end)
end
map("n", "it", timestamp, "Insert timestamp")
map("n", "xit", timestamp, "Insert timestamp")
map(both, "xpt", function()
  local value = fn.expand "<cword>"
  if fn.mode() ~= "n" then
    local _, lines = selection()
    value = vim.trim(table.concat(lines, "\n"))
  end
  local seconds = tonumber(value)
  if not seconds then
    return vim.notify("Select a Unix timestamp", vim.log.levels.WARN)
  end
  if math.abs(seconds) >= 1e12 then
    seconds = seconds / 1000
  end
  local ok, date = pcall(os.date, "%Y-%m-%d %H:%M:%S", seconds)
  if not ok or not date then
    return vim.notify("Invalid timestamp", vim.log.levels.WARN)
  end
  fn.setreg("+", date)
  vim.notify(date)
end, "Parse and copy Unix timestamp")

for key, above in pairs { ij = false, ik = true } do
  map("n", key, function()
    local row, col = unpack(api.nvim_win_get_cursor(0))
    local count = vim.v.count1
    fn.append(above and row - 1 or row, fn["repeat"]({ "" }, count))
    api.nvim_win_set_cursor(0, { above and row + count or row, col })
  end, above and "Insert blank line above" or "Insert blank line below")
end
map("n", "ib", function()
  local buffers = vim.tbl_filter(function(b)
    return b.bufnr ~= api.nvim_get_current_buf()
  end, fn.getbufinfo { buflisted = 1 })
  if #buffers == 0 then
    return vim.notify "No other listed buffers"
  end
  vim.ui.select(buffers, {
    prompt = "Insert buffer",
    format_item = function(b)
      return b.bufnr .. " " .. fn.fnamemodify(b.name, ":~:.")
    end,
  }, function(b)
    if not b or not api.nvim_buf_is_valid(b.bufnr) then
      return
    end
    fn.bufload(b.bufnr)
    api.nvim_put(api.nvim_buf_get_lines(b.bufnr, 0, -1, false), "c", false, true)
  end)
end, "Insert buffer contents")
map("n", "is", function()
  local ls = require "luasnip"
  local snippets = {}
  for _, group in
    pairs(ls.available(function(s)
      return s
    end))
  do
    vim.list_extend(snippets, group)
  end
  if #snippets == 0 then
    return vim.notify "No snippets available for this buffer"
  end
  vim.ui.select(snippets, {
    prompt = "Insert snippet",
    format_item = function(s)
      return s.trigger .. "  " .. s.name
    end,
  }, function(s)
    if s then
      ls.snip_expand(s)
    end
  end)
end, "Insert snippet")

local function highlight(pattern)
  if not pattern or pattern == "" then
    return
  end
  local ok, id = pcall(fn.matchadd, "Search", pattern)
  if not ok then
    return vim.notify(id, vim.log.levels.WARN)
  end
  local ids = vim.w.space_matches or {}
  table.insert(ids, id)
  vim.w.space_matches = ids
end
map("n", "hhw", function()
  local word = fn.expand "<cword>"
  if word ~= "" then
    highlight([[\V\<]] .. fn.escape(word, "\\") .. [[\>]])
  end
end, "Highlight word")
for key, whole in pairs { hhr = false, hhl = true } do
  map("n", key, function()
    vim.ui.input({ prompt = "Vim pattern: " }, function(pattern)
      if not pattern or pattern == "" then
        return
      end
      highlight(whole and [[^.*\%(]] .. pattern .. [[\m\).*$]] or pattern)
    end)
  end, whole and "Highlight matching lines" or "Highlight pattern")
end
map("n", "hhu", function()
  for _, id in ipairs(vim.w.space_matches or {}) do
    pcall(fn.matchdelete, id)
  end
  vim.w.space_matches = nil
end, "Clear manual highlights")

map("n", "tw", "<cmd>setlocal list!<CR>", "Toggle whitespace")
map("n", "ti", function()
  require("lazy").load { plugins = { "indent-blankline.nvim" } }
  vim.cmd.IBLToggle()
end, "Toggle indent guides")
map("n", "tf", function()
  if vim.wo.colorcolumn == "" then
    vim.wo.colorcolumn = vim.w.space_column or (vim.bo.textwidth > 0 and "+0" or "80")
  else
    vim.w.space_column, vim.wo.colorcolumn = vim.wo.colorcolumn, ""
  end
end, "Toggle column guide")
map("n", "tnn", "<cmd>setlocal number!<CR>", "Toggle line numbers")
map("n", "tnr", "<cmd>setlocal relativenumber!<CR>", "Toggle relative numbers")
map("n", "tna", "<cmd>setlocal number norelativenumber<CR>", "Use absolute numbers")

-- WhichKey v3 caches trigger mappings per buffer. Leave explicit :WhichKey queries available.
local triggers
map("n", "tK", function()
  local config, buf = require "which-key.config", require "which-key.buf"
  if triggers then
    config.triggers, triggers = triggers, nil
  else
    triggers, config.triggers = config.triggers, { modes = {}, mappings = {} }
  end
  buf.clear()
  buf.get()
  vim.notify("WhichKey hints " .. (triggers and "off" or "on"))
end, "Toggle WhichKey hints")
