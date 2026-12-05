local mason = require("codeart.utils").safe_require("mason")
if not mason then
  return
end

local mason_config = {
  ui = {
    border = "single",
  },
}

local config = require("codeart.settings").config
if config.mason then
  mason_config = vim.tbl_deep_extend("force", mason_config, config.mason)
end

-- Apple silicon: CodeArt's registry first, for the arm64 netcoredbg
-- (lua/codeart/mason_registry/). Your own config.mason.registries win.
local user_registries = type(config.mason) == "table" and config.mason.registries
if not user_registries and require("codeart.languages.util").use_codeart_registry() then
  mason_config.registries = { "lua:codeart.mason_registry", "github:mason-org/mason-registry" }
end

mason.setup(mason_config)
