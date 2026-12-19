-- Big files (config.bigfile, docs/lsp-treesitter.md#big-files).
--
-- snacks.nvim's bigfile module gives a file that is larger than `size` bytes,
-- or whose lines average more than `line_length` characters, the filetype
-- "bigfile". Because of that filetype no language server starts and no
-- Tree-sitter parser is loaded for the buffer (CodeArt starts both from
-- FileType). setup() below turns off the rest that works from the buffer or
-- window: folds, indent guides, matching-pair highlighting and completion.
-- Regular syntax highlighting is kept (snacks sets 'syntax' to the real
-- filetype).

local M = {}

---The merged config.bigfile table, or nil when the guard is off.
---@return table|nil
function M.options()
  local s = require("codeart.settings").config.bigfile
  if type(s) ~= "table" or s.enabled == false then
    return nil
  end
  return s
end

---@return boolean
function M.enabled()
  return M.options() ~= nil
end

---Called by snacks.bigfile (inside the buffer's window) when a big file is
---detected. Replaces snacks' own default setup().
---@param ctx { buf: integer, ft: string }
function M.setup(ctx)
  local buf = ctx.buf
  vim.b[buf].codeart_bigfile = true
  -- Folds: Tree-sitter folds are global ('foldmethod' is "expr" in
  -- options.lua); snacks.util.wo also keeps this for other windows that show
  -- the buffer.
  require("snacks").util.wo(0, { foldmethod = "manual", foldenable = false, statuscolumn = "", conceallevel = 0 })
  -- Matching pairs (matchparen, and vim-matchup which replaces it).
  if vim.fn.exists(":NoMatchParen") ~= 0 then
    vim.cmd("NoMatchParen")
  end
  vim.b[buf].matchup_matchparen_enabled = 0
  -- Indent guides (indent-blankline also skips the "bigfile" filetype, see
  -- plugins/indent-blankline.lua; snacks.indent reads this variable).
  vim.b[buf].snacks_indent = false
  -- Completion (blink.cmp reads vim.b.completion) and other buffer-local
  -- switches snacks knows about.
  vim.b[buf].completion = false
  vim.b[buf].minianimate_disable = true
  vim.b[buf].minihipatterns_disable = true
  -- Keep regular syntax highlighting: the filetype is "bigfile", so set
  -- 'syntax' to the file's real filetype once this FileType event is done.
  vim.schedule(function()
    if vim.api.nvim_buf_is_valid(buf) then
      vim.bo[buf].syntax = ctx.ft
    end
  end)
end

---The snacks.nvim `bigfile` options built from config.bigfile.
---@return table
function M.snacks_opts()
  local s = M.options() or {}
  return {
    enabled = M.enabled(),
    notify = s.notify ~= false,
    size = s.size,
    line_length = s.line_length,
    setup = M.setup,
  }
end

return M
