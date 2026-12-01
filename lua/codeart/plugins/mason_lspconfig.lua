-- Apply vim.lsp.config / LspAttach before enabling Mason-installed servers.
require("codeart.plugins.lsp.lsp")

local mason_lspconfig = require("codeart.utils").safe_require("mason-lspconfig")
if not mason_lspconfig then
  return
end

local mason_lspconfig_config = {
  automatic_enable = true,
}

local config = require("codeart.settings").config
if config.mason_lspconfig then
  mason_lspconfig_config = vim.tbl_deep_extend("force", mason_lspconfig_config, config.mason_lspconfig)
end

-- Mason packages a language pack uses as a tool, not as a language server
-- (e.g. stylua runs through conform.nvim).
local exclude = require("codeart.languages").get_tools().lsp_exclude
local auto = mason_lspconfig_config.automatic_enable
if #exclude > 0 then
  if auto == true then
    mason_lspconfig_config.automatic_enable = { exclude = vim.deepcopy(exclude) }
  elseif type(auto) == "table" and auto.exclude then
    for _, name in ipairs(exclude) do
      if not vim.tbl_contains(auto.exclude, name) then
        table.insert(auto.exclude, name)
      end
    end
  end
end

mason_lspconfig.setup(mason_lspconfig_config)

return mason_lspconfig
