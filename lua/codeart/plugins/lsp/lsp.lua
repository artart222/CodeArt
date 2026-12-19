if vim.g.codeart_lsp_loaded then
  return
end
vim.g.codeart_lsp_loaded = true

local lsp_utils = require("codeart.plugins.lsp.utils")

local function get_capabilities()
  local caps
  if require("codeart.utils").is_plugin_installed("blink.cmp") then
    caps = require("blink.cmp").get_lsp_capabilities()
  else
    caps = vim.lsp.protocol.make_client_capabilities()
  end
  -- nvim-lsp-file-operations sends these when a file is renamed, created or
  -- deleted in neo-tree; servers only use them when the client says so.
  if not require("codeart.settings").disable_plugins.lsp_file_operations then
    caps = vim.tbl_deep_extend("force", caps, {
      workspace = {
        fileOperations = {
          didRename = true,
          willRename = true,
          didCreate = true,
          willCreate = true,
          didDelete = true,
          willDelete = true,
        },
      },
    })
  end
  return caps
end

vim.lsp.config("*", {
  capabilities = get_capabilities(),
})

local lsp_attach_group = vim.api.nvim_create_augroup("CodeArtLspAttach", { clear = true })

vim.api.nvim_create_autocmd("LspAttach", {
  group = lsp_attach_group,
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client then
      return
    end

    local bufnr = args.buf

    if lsp_utils.has_conform_formatter(bufnr) then
      client.server_capabilities.documentFormattingProvider = false
      client.server_capabilities.documentRangeFormattingProvider = false
    end

    -- Inlay hints (config.inlay_hints) and code lens (config.code_lens).
    require("codeart.plugins.lsp.hints").attach(client, bufnr)

    -- LSP-first folding with Tree-sitter fallback (respects bigfile).
    require("codeart.plugins.lsp.folding").attach(client, bufnr)
  end,
})

vim.api.nvim_create_autocmd("LspDetach", {
  group = lsp_attach_group,
  callback = function(args)
    require("codeart.plugins.lsp.folding").detach(args.data.client_id, args.buf)
  end,
})

vim.diagnostic.config({
  virtual_text = false,
})

-- Language packs: server defaults, then enable pack servers that are on PATH
-- but not from Mason (mason-lspconfig enables the Mason ones). config.lsp
-- below runs afterwards, so vim.lsp.config/vim.lsp.enable there win.
local packs = require("codeart.languages").get_tools()
for server, cfg in pairs(packs.lsp_config) do
  vim.lsp.config(server, cfg)
end
for _, server in ipairs(packs.lsp) do
  local ok, cfg = pcall(function()
    return vim.lsp.config[server]
  end)
  local cmd = ok and type(cfg) == "table" and cfg.cmd or nil
  if type(cmd) == "table" and type(cmd[1]) == "string" and vim.fn.executable(cmd[1]) == 1 then
    vim.lsp.enable(server)
  end
end

if require("codeart.settings").config.lsp ~= nil then
  require("codeart.settings").config.lsp()
end
