-- Block comments: `gb{motion}`, `gb` in visual mode and `gbc` (current line)
-- wrap the range in the language's block comment markers (/* */, <!-- -->,
-- --[[ ]], ...) or remove them when the range is already wrapped. Markers come
-- from the commentstring at the range start (treesitter- and ts-comments-aware),
-- then from ts-comments' alternatives, then from the table below. Languages
-- without block comments fall back to Neovim's line comments (like `gc`).
-- Ruby (=begin/=end) and MATLAB/Octave (%{ %}) markers must sit on their own
-- lines, so those languages always work linewise: marker lines are added above
-- and below the range, or removed when they already surround it.
local M = {}

local slash = { "/*", "*/" }
local xml = { "<!--", "-->" }
local ml = { "(*", "*)" }
local lisp = { "#|", "|#" }
local mat = { "%{", "%}", own_line = true } -- alone on their lines, indent allowed
-- stylua: ignore
M.blocks = {
  c = slash, cpp = slash, c_sharp = slash, cs = slash, java = slash, javascript = slash, typescript = slash,
  tsx = slash, css = slash, scss = slash, less = slash, go = slash, rust = slash, php = slash, kotlin = slash,
  swift = slash, scala = slash, dart = slash, glsl = slash, objc = slash, sql = slash, groovy = slash,
  html = xml, xml = xml, vue = xml, svelte = xml, astro = xml, markdown = xml,
  lua = { "--[[", "]]" }, haskell = { "{-", "-}" }, ocaml = ml, fsharp = ml, julia = { "#=", "=#" },
  nim = { "#[", "]#" }, ps1 = { "<#", "#>" }, racket = lisp, lisp = lisp, scheme = lisp, pascal = { "{", "}" },
  ruby = { "=begin", "=end", own_line = true, col0 = true }, matlab = mat, octave = mat,
}

---Split a commentstring like "/* %s */" into its left and right parts.
function M.split(cs)
  return (cs or ""):match("^%s*(.-)%s*%%s%s*(.-)%s*$")
end

---Language and filetype at a 0-based position (honors injections, e.g. <script> in HTML).
local function lang_at(row, col)
  local ft, lang = vim.bo.filetype, nil
  local ok, parser = pcall(vim.treesitter.get_parser, 0, nil, { error = false })
  if ok and parser then
    parser:parse(true)
    lang = parser:language_for_range({ row, col, row, col }):lang()
    ft = vim.treesitter.language.get_filetypes(lang)[1] or lang
  end
  return lang or ft, ft
end

---Context-aware commentstring at a 0-based position (moves the cursor there).
function M.commentstring(row, col)
  vim.api.nvim_win_set_cursor(0, { row + 1, col })
  local lang, ft = lang_at(row, col)
  return vim.filetype.get_option(ft, "commentstring"), lang, ft
end

---Block markers at a 0-based position as { left, right, own_line?, col0? },
---or nil when the language has none.
function M.markers(row, col)
  local cs, lang, ft = M.commentstring(row, col)
  local block = M.blocks[lang] or M.blocks[ft] or M.blocks[vim.bo.filetype]
  if block and block.own_line then
    return block
  end
  local l, r = M.split(cs)
  if l and r ~= "" then
    return { l, r }
  end
  local ok, comments = pcall(require, "ts-comments.comments")
  for _, alt in ipairs(ok and comments.resolve(ft) or {}) do
    l, r = M.split(alt)
    if l and r ~= "" then
      return { l, r }
    end
  end
  return block
end

---Toggle own-line markers (Ruby, MATLAB) around 0-based rows srow..erow.
local function toggle_own_line(srow, erow, block)
  local function is_marker(row, marker)
    local line = vim.api.nvim_buf_get_lines(0, row, row + 1, false)[1]
    if not line then
      return false
    elseif block.col0 then -- Ruby allows text after =begin/=end, but no indent.
      return line == marker or line:match("^" .. vim.pesc(marker) .. "%s") ~= nil
    end
    return vim.trim(line) == marker
  end
  local function find(row, step, marker)
    while row >= 0 and row < vim.api.nvim_buf_line_count(0) do
      if is_marker(row, marker) then
        return row
      end
      row = row + step
    end
  end
  -- Marker lines are the range's own first/last lines or the lines around it.
  -- `gbc` on a lone marker line finds its partner and removes the pair.
  local first = is_marker(srow, block[1]) and srow or srow - 1
  local last = erow > first and is_marker(erow, block[2]) and erow or erow + 1
  if srow == erow and first == srow then
    last = find(srow + 1, 1, block[2])
  elseif srow == erow and is_marker(srow, block[2]) then
    first, last = find(srow - 1, -1, block[1]), srow
  end
  local function wrapped()
    return first and last and first >= 0 and first < last and is_marker(first, block[1]) and is_marker(last, block[2])
  end
  if wrapped() then
    vim.api.nvim_buf_set_lines(0, last, last + 1, false, {})
    vim.api.nvim_buf_set_lines(0, first, first + 1, false, {})
    return vim.api.nvim_win_set_cursor(0, { math.min(first + 1, vim.api.nvim_buf_line_count(0)), 0 })
  end
  local indent = block.col0 and "" or vim.api.nvim_buf_get_lines(0, srow, srow + 1, false)[1]:match("^%s*")
  vim.api.nvim_buf_set_lines(0, erow + 1, erow + 1, false, { indent .. block[2] })
  vim.api.nvim_buf_set_lines(0, srow, srow, false, { indent .. block[1] })
  vim.api.nvim_win_set_cursor(0, { srow + 2, 0 })
end

---Toggle a block comment over a 0-based range (end column exclusive).
function M.toggle(srow, scol, erow, ecol, linewise)
  local lines = vim.api.nvim_buf_get_lines(0, srow, erow + 1, false)
  if linewise then
    scol, ecol = #lines[1]:match("^%s*"), #lines[#lines]:match("^(.-)%s*$")
  end
  local block = M.markers(srow, scol)
  if not block then
    return require("vim._comment").toggle_lines(srow + 1, erow + 1, { srow + 1, scol })
  elseif block.own_line then
    return toggle_own_line(srow, erow, block)
  end
  local l, r = block[1], block[2]
  local text = table.concat(vim.api.nvim_buf_get_text(0, srow, scol, erow, ecol, {}), "\n")
  local inner = text:match("^" .. vim.pesc(l) .. " ?(.-) ?" .. vim.pesc(r) .. "$")
  local new = inner or (l .. " " .. text .. " " .. r)
  vim.api.nvim_buf_set_text(0, srow, scol, erow, ecol, vim.split(new, "\n", { plain = true }))
  vim.api.nvim_win_set_cursor(0, { srow + 1, scol })
end

---Operator function for `g@`. Called without arguments it returns "g@" (expr maps).
function M.operator(motion)
  if motion == nil then
    vim.o.operatorfunc = "v:lua.require'codeart.block_comment'.operator"
    return "g@"
  end
  local s, e = vim.api.nvim_buf_get_mark(0, "["), vim.api.nvim_buf_get_mark(0, "]")
  local last = vim.api.nvim_buf_get_lines(0, e[1] - 1, e[1], false)[1] or ""
  local ecol = math.min(e[2], #last)
  ecol = ecol < #last and ecol + 1 + vim.str_utf_end(last, ecol + 1) or ecol
  M.toggle(s[1] - 1, s[2], e[1] - 1, ecol, motion ~= "char")
end

return M
