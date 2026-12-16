-- VS Code style "select next match" and "select all matches" on top of
-- Neovim 0.13's built-in multicursor (config.multicursor, opt-in).
--
-- No plugin: it uses the built-in zq operator (a cursor at every match, each
-- with its own Visual selection, :help zq) and the "nvim.multicursor"
-- extmark namespace (:help mcursor-api). On Neovim < 0.13 nothing is mapped
-- and nothing runs.
--
--   next  Normal: select the word under the cursor (like the first Ctrl+D in
--         VS Code). Visual: add the next match of the selected text as
--         another cursor; it wraps around and skips matches that already
--         have a cursor.
--   all   Normal / Visual: a cursor on every match of the word / selection.
--
-- Matching is exact: case-sensitive (ignores 'ignorecase'), literal (no
-- regex), whole word for a word; a selection may span lines. Afterwards edit
-- as usual (c, d, I, A, ...): the built-in multicursor repeats it at every
-- cursor. <C-l> clears the cursors and Q toggles one. In Normal mode <Esc>
-- clears them too while there are two or more; otherwise <Esc> keeps
-- whatever it did before (M.setup()).
--
-- With config.multicursor.statusline (on by default) the lualine status line
-- shows how many cursors there are while there is more than one
-- (M.statusline(), also usable in your own 'statusline').

local M = {}

M.min_version = "nvim-0.13"

---@return boolean
function M.supported()
  return vim.fn.has(M.min_version) == 1
end

---The merged config.multicursor table, or nil when the feature is off.
---@return table|nil
function M.options()
  local s = require("codeart.settings").config.multicursor
  if type(s) ~= "table" or s.enabled ~= true then
    return nil
  end
  return s
end

---@return boolean
function M.enabled()
  return M.options() ~= nil
end

local function ns()
  return vim.api.nvim_create_namespace("nvim.multicursor")
end

---How many cursors the buffer has: the cursors in the "nvim.multicursor"
---namespace plus the primary cursor (the one you move; it has no extmark),
---counting a place once when two cursors share it. 0 when there are no
---extra cursors (a lone cursor is not a multicursor), so it is never 1.
---@param buf? integer buffer, default the current one
---@return integer
function M.count(buf)
  if not M.supported() then
    return 0
  end
  buf = (buf == nil or buf == 0) and vim.api.nvim_get_current_buf() or buf
  if not vim.api.nvim_buf_is_valid(buf) then
    return 0
  end
  local marks = vim.api.nvim_buf_get_extmarks(buf, ns(), 0, -1, {})
  if #marks == 0 then
    return 0
  end
  local at = {}
  local n = 0
  local function add(row, col)
    local key = row .. ":" .. col
    if not at[key] then
      at[key] = true
      n = n + 1
    end
  end
  for _, m in ipairs(marks) do
    add(m[2], m[3])
  end
  if buf == vim.api.nvim_get_current_buf() then
    local c = vim.api.nvim_win_get_cursor(0)
    add(c[1] - 1, c[2])
  else
    n = n + 1
  end
  return n >= 2 and n or 0
end

---Text for a status line: "󰗧 3" (the icon and the number of cursors) while
---there are two or more, otherwise "". Always "" on Neovim < 0.13, when
---config.multicursor.enabled is not true or config.multicursor.statusline is
---false. Never raises.
---@return string
function M.statusline()
  local ok, text = pcall(function()
    local opts = M.options()
    if not opts or opts.statusline == false or not M.supported() then
      return ""
    end
    local n = M.count()
    if n < 2 then
      return ""
    end
    local icon = type(opts.statusline_icon) == "string" and opts.statusline_icon or ""
    return (icon ~= "" and (icon .. " ") or "") .. n
  end)
  return ok and text or ""
end

-- Redraw the status line so a count that just changed shows at once.
local function refresh()
  local opts = M.options()
  if opts and opts.statusline ~= false then
    vim.cmd.redrawstatus()
  end
end

-- Literal, case-sensitive pattern for text (optionally as a whole word).
-- kind: "word" (whole word), "line" (whole lines, from a linewise V
-- selection) or nil (anywhere).
local function pattern(text, kind)
  local p = vim.fn.escape(text, [[\]]):gsub("\n", [[\n]])
  if kind == "line" then
    return [[\V\C\^]] .. p .. [[\$]]
  end
  local whole = kind == "word"
  return [[\V\C]] .. (whole and [[\<]] or "") .. p .. (whole and [[\>]] or "")
end

-- What the last "next" / "all" selected: the word (Normal mode) or the
-- lines (linewise V), so the Visual presses that follow keep matching whole
-- words or whole lines. A selection you make yourself matches anywhere,
-- like VS Code.
local last = {}

local function whole_word(text)
  return last.buf == vim.api.nvim_get_current_buf() and last.text == text
end

-- How the selection matches: whole lines (linewise V), whole words (the word
-- selected by "next" / "all" in Normal mode), or anywhere.
local function kind(text, linewise)
  if linewise then
    return "line"
  end
  if whole_word(text) then
    return last.kind
  end
  return nil
end

-- Positions are { lnum, col }: 1-based line, 0-based byte column.
local function cursor_at(at)
  return vim.api.nvim_buf_get_extmarks(0, ns(), { at[1] - 1, at[2] }, { at[1] - 1, at[2] }, {})
end

-- The first match of pat after the cursor (wrapping) that has no cursor yet.
-- Returns its start and end (inclusive), or nil. Moves the cursor.
local function next_free(pat, from, primary)
  vim.api.nvim_win_set_cursor(0, from)
  local first
  while true do
    local p = vim.fn.searchpos(pat, "w")
    if p[1] == 0 then
      return nil
    end
    local at = { p[1], p[2] - 1 }
    if first and vim.deep_equal(at, first) then
      return nil
    end
    first = first or at
    if not vim.deep_equal(at, primary) and #cursor_at(at) == 0 then
      local e = vim.fn.searchpos(pat, "cenW")
      return at, { e[1], e[2] - 1 }
    end
  end
end

-- A cursor, with its own selection, on the text s..e.
local function place(pat, s, e)
  vim.fn.setreg("/", pat)
  vim.api.nvim_buf_set_mark(0, "<", s[1], s[2], {})
  vim.api.nvim_buf_set_mark(0, ">", e[1], e[2], {})
  vim.cmd("normal! gvzqgn")
end

-- The primary cursor takes the match at "at" (a cursor there is removed) and
-- every cursor selects its own match.
local function take_primary(pat, at)
  vim.api.nvim_win_set_cursor(0, at)
  for _, m in ipairs(cursor_at(at)) do
    vim.api.nvim_buf_del_extmark(0, ns(), m[1])
  end
  vim.fn.setreg("/", pat)
  vim.cmd("normal! gn\27")
  vim.bo.follow = true
  -- Typed, not executed: the multicursor replays it at every cursor.
  vim.api.nvim_feedkeys("gv", "nti", false)
end

-- The selected text, its start and end, and whether it is linewise.
-- Linewise (V): whole lines, from column 0 of the first to the last byte of
-- the last. A single-line block (<C-v>) is the same as a charwise selection.
local function selection()
  local a, b = vim.fn.getpos("v"), vim.fn.getpos(".")
  if vim.fn.mode() == "V" then
    local l1, l2 = math.min(a[2], b[2]), math.max(a[2], b[2])
    local lines = vim.api.nvim_buf_get_lines(0, l1 - 1, l2, false)
    local last_len = #(lines[#lines] or "")
    return table.concat(lines, "\n"), { l1, 0 }, { l2, math.max(last_len - 1, 0) }, true
  end
  if a[2] > b[2] or (a[2] == b[2] and a[3] > b[3]) then
    a, b = b, a
  end
  local text = table.concat(vim.fn.getregion(a, b, { type = "v" }), "\n")
  return text, { a[2], a[3] - 1 }, { b[2], b[3] - 1 }, false
end

-- The word under (or after) the cursor: pattern, start and end.
local function word()
  local w = vim.fn.expand("<cword>")
  if w == "" then
    return nil
  end
  local whole = vim.fn.match(w, [[^\k\+$]]) == 0
  local pat = pattern(w, whole and "word" or nil)
  local lnum, col = vim.fn.line("."), vim.fn.col(".") - 1
  local s = vim.fn.searchpos(pat, "bcn", lnum)
  if s[1] == 0 or col > s[2] - 1 + #w - 1 then
    s = vim.fn.searchpos(pat, "cn", lnum)
  end
  if s[1] == 0 then
    return nil
  end
  last = whole and { buf = vim.api.nvim_get_current_buf(), text = w, kind = "word" } or {}
  return pat, { s[1], s[2] - 1 }, { s[1], s[2] - 1 + #w - 1 }
end

-- Visual mode on s..e.
local function select_range(s, e)
  vim.api.nvim_win_set_cursor(0, s)
  vim.cmd("normal! v")
  vim.api.nvim_win_set_cursor(0, e)
end

local function ready()
  -- The built-in multicursor replays a mapping at every cursor; the primary
  -- cursor does the work.
  if not M.supported() or vim.v.cascading then
    return false
  end
  local mode = vim.fn.mode()
  if mode == "\22" then
    if vim.fn.line("v") ~= vim.fn.line(".") then
      vim.notify("multicursor: multi-line Visual block (<C-v>) is not supported", vim.log.levels.WARN)
      return false
    end
    return true
  end
  if mode ~= "n" and mode ~= "v" and mode ~= "V" then
    vim.notify("multicursor: use Normal mode or Visual mode (v, V)", vim.log.levels.WARN)
    return false
  end
  return true
end

---Normal mode: select the word under the cursor. Visual mode: add the next
---match of the selection as a cursor.
function M.next()
  if not ready() then
    return
  end
  if vim.fn.mode() == "n" then
    local _, s, e = word()
    if s then
      select_range(s, e)
    end
    return
  end
  local text, s, e, linewise = selection()
  if text == "" then
    return
  end
  if linewise then
    last = { buf = vim.api.nvim_get_current_buf(), text = text, kind = "line" }
  end
  local pat = pattern(text, kind(text, linewise))
  vim.cmd("normal! \27")
  local ms, me = next_free(pat, e, s)
  if not ms then
    vim.notify("multicursor: no more matches", vim.log.levels.INFO)
    vim.cmd("normal! gv")
    return
  end
  place(pat, s, e)
  place(pat, ms, me)
  take_primary(pat, ms)
  refresh()
end

---A cursor on every match of the word under the cursor, or of the selection.
function M.all()
  if not ready() then
    return
  end
  local pat, s
  if vim.fn.mode() == "n" then
    pat, s = word()
    if not pat then
      return
    end
  else
    local text, linewise
    text, s, _, linewise = selection()
    if text == "" then
      return
    end
    if linewise then
      last = { buf = vim.api.nvim_get_current_buf(), text = text, kind = "line" }
    end
    pat = pattern(text, kind(text, linewise))
  end
  vim.cmd("normal! \27")
  local view = vim.fn.winsaveview()
  vim.fn.setreg("/", pat)
  vim.cmd("normal! ggVGzqgn")
  vim.fn.winrestview(view)
  take_primary(pat, s)
  refresh()
end

-- What Neovim 0.13's built-in <C-l> does (:help CTRL-L-default, defined in
-- runtime/lua/vim/_core/defaults.lua): stop the search highlight, update
-- diffs, clear the multicursors and redraw. Done directly, not by feeding
-- <C-l>, so it works the same when <C-l> is mapped to something else (window
-- navigation, for example).
local function clear_cursors()
  vim.cmd("nohlsearch")
  vim.cmd("diffupdate")
  vim.api.nvim_buf_clear_namespace(0, ns(), 0, -1)
  vim.cmd("normal! \12")
end

-- <Esc> in Normal mode: clear the cursors while there are two or more, and
-- otherwise do what <Esc> did before. An <Esc> mapping that was there before
-- (a plugin loaded before CodeArt's key maps) is kept and run instead; one
-- defined later (user/keymaps.lua) replaces this mapping as usual.
local function map_escape()
  local prev = vim.fn.maparg("<Esc>", "n", false, true)
  if not prev or not prev.lhs or prev.lhs == "" then
    prev = nil
  end
  local function feed(keys, remap)
    if keys and keys ~= "" then
      vim.api.nvim_feedkeys(keys, remap and "m" or "n", false)
    end
  end
  local function fallback()
    if not prev then
      return
    end
    if prev.callback then
      if prev.expr == 1 then
        -- replace_keycodes (on by default for Lua mappings): <...> in the
        -- returned keys stand for the keys themselves.
        local keys = prev.callback()
        if type(keys) == "string" and prev.replace_keycodes == 1 then
          keys = vim.keycode(keys)
        end
        feed(type(keys) == "string" and keys or "", prev.noremap == 0)
      else
        prev.callback()
      end
    elseif prev.rhs and prev.rhs ~= "" then
      local rhs = prev.expr == 1 and vim.api.nvim_eval(prev.rhs) or prev.rhs
      -- maparg() returns the rhs as typed, also with replace_keycodes.
      rhs = vim.keycode(rhs)
      feed(rhs, prev.noremap == 0)
    end
  end
  vim.keymap.set("n", "<Esc>", function()
    if M.count() >= 2 then
      clear_cursors()
      return
    end
    fallback()
  end, { desc = "Multicursor: clear cursors (otherwise <Esc>)" })
end

---Map the keys of config.multicursor (nothing on Neovim < 0.13).
function M.setup()
  local opts = M.options()
  if not opts or not M.supported() then
    return
  end
  local keys = opts.keys or {}
  if keys.next then
    vim.keymap.set({ "n", "x" }, keys.next, M.next, { desc = "Multicursor: select word / add next match" })
  end
  if keys.all then
    vim.keymap.set({ "n", "x" }, keys.all, M.all, { desc = "Multicursor: cursor on all matches" })
  end
  map_escape()
end

return M
