-- Built-in LSP folding with Tree-sitter fallback.
--
-- options.lua sets global foldmethod="expr", foldexpr="v:lua.vim.treesitter.foldexpr()"
-- and foldtext="". When a language server that supports textDocument/foldingRange
-- attaches to a non-bigfile buffer, switch its windows to vim.lsp.foldexpr(); when
-- the last folding-capable server detaches, fall back to Tree-sitter folding.

local M = {}

local LSP_FOLDEXPR = "v:lua.vim.lsp.foldexpr()"
local TS_FOLDEXPR = "v:lua.vim.treesitter.foldexpr()"

local function is_bigfile(bufnr)
  return vim.bo[bufnr].filetype == "bigfile" or vim.b[bufnr].codeart_bigfile == true
end

local function supports_folding(client, bufnr)
  return client ~= nil and client:supports_method("textDocument/foldingRange", bufnr)
end

---Called from LspAttach.
function M.attach(client, bufnr)
  if is_bigfile(bufnr) or not supports_folding(client, bufnr) then
    return
  end
  for _, win in ipairs(vim.fn.win_findbuf(bufnr)) do
    vim.wo[win][0].foldmethod = "expr"
    vim.wo[win][0].foldexpr = LSP_FOLDEXPR
  end
end

---Called from LspDetach.
function M.detach(client_id, bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) or is_bigfile(bufnr) then
    return
  end
  for _, c in ipairs(vim.lsp.get_clients({ bufnr = bufnr })) do
    if c.id ~= client_id and supports_folding(c, bufnr) then
      return
    end
  end
  for _, win in ipairs(vim.fn.win_findbuf(bufnr)) do
    if vim.wo[win].foldexpr == LSP_FOLDEXPR then
      vim.wo[win][0].foldmethod = "expr"
      vim.wo[win][0].foldexpr = TS_FOLDEXPR
    end
  end
end

return M
