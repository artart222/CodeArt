-- Block comments: `gb{motion}`, `gb` in visual mode and `gbc` (current line)
-- wrap the range in the language's block comment markers (/* */, <!-- -->,
-- --[[ ]], ...) or remove them when the range is already wrapped. Markers come
-- from the commentstring at the range start (treesitter- and ts-comments-aware),
-- then from ts-comments' alternatives, then from the table below. Languages
-- without block comments fall back to Neovim's line comments (like `gc`).
local M = {}

local slash = { "/*", "*/" }
local xml = { "<!--", "-->" }
-- stylua: ignore
M.blocks = {
  c = slash, cpp = slash, c_sharp = slash, cs = slash, java = slash, javascript = slash, typescript = slash,
  tsx = slash, css = slash, scss = slash, less = slash, go = slash, rust = slash, php = slash, kotlin = slash,
  swift = slash, scala = slash, dart = slash, glsl = slash, objc = slash, sql = slash, groovy = slash,
  html = xml, xml = xml, vue = xml, svelte = xml, astro = xml, markdown = xml,
  lua = { "--[[", "]]" }, haskell = { "{-", "-}" }, ocaml = { "(*", "*)" },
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

---Block markers at a 0-based position, or nil when the language has none.
function M.markers(row, col)
  local cs, lang, ft = M.commentstring(row, col)
  local l, r = M.split(cs)
  if l and r ~= "" then
    return l, r
  end
  local ok, comments = pcall(require, "ts-comments.comments")
  for _, alt in ipairs(ok and comments.resolve(ft) or {}) do
    l, r = M.split(alt)
    if l and r ~= "" then
      return l, r
    end
  end
  local block = M.blocks[lang] or M.blocks[ft] or M.blocks[vim.bo.filetype]
  if block then
    return block[1], block[2]
  end
end

---Toggle a block comment over a 0-based range (end column exclusive).
function M.toggle(srow, scol, erow, ecol, linewise)
  local lines = vim.api.nvim_buf_get_lines(0, srow, erow + 1, false)
  if linewise then
    scol, ecol = #lines[1]:match("^%s*"), #lines[#lines]:match("^(.-)%s*$")
  end
  local l, r = M.markers(srow, scol)
  if not l then
    return require("vim._comment").toggle_lines(srow + 1, erow + 1, { srow + 1, scol })
  end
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
