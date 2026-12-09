-- CodeArt's own Mason registry ("lua:codeart.mason_registry"), listed before
-- mason-org's (lua/codeart/plugins/mason.lua). Each entry replaces the
-- package of the same name in mason-org's registry.
--   jdtls       mason-org's package downloads a jdtls build that does not
--               exist (404). This one has a working URL. See jdtls.lua.
--   netcoredbg  Apple silicon Macs only (unless netcoredbg_arm64 is false):
--               mason-org's package downloads the Intel (osx-amd64) build,
--               which cannot debug programs of an arm64 .NET SDK. This one
--               is the same release with Samsung's osx-arm64 build.
local index = {
  jdtls = "codeart.mason_registry.jdtls",
}
if require("codeart.languages.util").use_arm64_netcoredbg() then
  index.netcoredbg = "codeart.mason_registry.netcoredbg"
end
return index
