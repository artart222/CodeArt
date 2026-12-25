-- Language-agnostic LSP code-action helpers.
local M = {}

local ORGANIZE_IMPORTS_KINDS = {
  "source.organizeImports",
  "source.organizeImports.ruff",
}

local function supports_code_action(client)
  if type(client.supports_method) == "function" then
    return client:supports_method("textDocument/codeAction")
  end
  local caps = client.server_capabilities
  return type(caps) == "table" and caps.codeActionProvider ~= nil and caps.codeActionProvider ~= false
end

local function advertised_organize_kind(client)
  local caps = client.server_capabilities
  local provider = type(caps) == "table" and caps.codeActionProvider or nil
  local kinds = type(provider) == "table" and provider.codeActionKinds or nil
  if type(kinds) ~= "table" then
    return nil
  end
  for _, wanted in ipairs(ORGANIZE_IMPORTS_KINDS) do
    for _, offered in ipairs(kinds) do
      if offered == wanted or offered:find(wanted .. ".", 1, true) == 1 then
        return offered
      end
    end
  end
  return nil
end

---Organize imports in bufnr (default: current buffer) using any attached
---LSP client that supports source.organizeImports.
---@param bufnr? integer
---@return boolean triggered true when a code-action request was sent
function M.organize_imports(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return false
  end
  local clients = vim.lsp.get_clients({ bufnr = bufnr })
  local eligible = {}
  local kind
  for _, client in ipairs(clients) do
    if supports_code_action(client) then
      eligible[#eligible + 1] = client
      kind = kind or advertised_organize_kind(client)
    end
  end
  if #eligible == 0 then
    vim.notify("Organize imports: no LSP client supporting code actions is attached.", vim.log.levels.INFO, {
      title = "CodeArt",
    })
    return false
  end
  local only = kind and { kind } or { "source.organizeImports" }
  vim.lsp.buf.code_action({
    bufnr = bufnr,
    context = { only = only, diagnostics = {} },
    apply = true,
  })
  return true
end

return M
