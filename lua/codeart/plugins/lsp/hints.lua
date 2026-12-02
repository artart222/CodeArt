-- Inlay hints and code lens (Neovim's built-in LSP UI).
--
-- Both are on by default for servers that support them:
--   config.inlay_hints = { enabled = true }
--   config.code_lens = { enabled = true }
-- <leader>lH toggles inlay hints and <leader>lC code lens in the current
-- buffer; <leader>lc runs the code lens on the cursor line.

local M = {}

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "CodeArt" })
end

local function setting(name)
  local s = require("codeart.settings").config[name]
  return type(s) == "table" and s.enabled ~= false
end

---Called from LspAttach.
function M.attach(client, bufnr)
  if setting("inlay_hints") and client:supports_method("textDocument/inlayHint", bufnr) then
    vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
  end
  if setting("code_lens") and client:supports_method("textDocument/codeLens", bufnr) then
    M.enable_codelens(true, bufnr)
  end
end

function M.toggle_inlay_hints()
  local on = not vim.lsp.inlay_hint.is_enabled({ bufnr = 0 })
  vim.lsp.inlay_hint.enable(on, { bufnr = 0 })
  notify("Inlay hints " .. (on and "on" or "off") .. " in this buffer")
end

local refresh_group = vim.api.nvim_create_augroup("CodeArtCodeLens", { clear = true })

---Turn code lens on or off for a buffer.
function M.enable_codelens(on, bufnr)
  bufnr = (bufnr == nil or bufnr == 0) and vim.api.nvim_get_current_buf() or bufnr
  if vim.lsp.codelens.enable then
    vim.lsp.codelens.enable(on, { bufnr = bufnr })
    return
  end
  -- Neovim without vim.lsp.codelens.enable(): refresh on the usual events.
  vim.api.nvim_clear_autocmds({ group = refresh_group, buffer = bufnr })
  vim.b[bufnr].codeart_codelens = on
  if on then
    vim.lsp.codelens.refresh({ bufnr = bufnr })
    vim.api.nvim_create_autocmd({ "BufEnter", "CursorHold", "InsertLeave" }, {
      group = refresh_group,
      buffer = bufnr,
      callback = function()
        vim.lsp.codelens.refresh({ bufnr = bufnr })
      end,
    })
  else
    vim.lsp.codelens.clear(nil, bufnr)
  end
end

function M.codelens_enabled(bufnr)
  bufnr = (bufnr == nil or bufnr == 0) and vim.api.nvim_get_current_buf() or bufnr
  if vim.lsp.codelens.is_enabled then
    return vim.lsp.codelens.is_enabled({ bufnr = bufnr })
  end
  return vim.b[bufnr].codeart_codelens == true
end

function M.toggle_codelens()
  local on = not M.codelens_enabled(0)
  M.enable_codelens(on, 0)
  notify("Code lens " .. (on and "on" or "off") .. " in this buffer")
end

function M.run_codelens()
  vim.lsp.codelens.run()
end

return M
