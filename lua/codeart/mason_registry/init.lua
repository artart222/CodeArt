-- CodeArt's own Mason registry ("lua:codeart.mason_registry"), listed before
-- mason-org's on Apple silicon Macs only (lua/codeart/plugins/mason.lua).
-- Each entry replaces the package of the same name in mason-org's registry.
--   netcoredbg  mason-org's package downloads the Intel (osx-amd64) build on
--               Apple silicon, which cannot debug programs of an arm64 .NET
--               SDK. This one is the same release with Samsung's
--               osx-arm64 build.
return {
  netcoredbg = "codeart.mason_registry.netcoredbg",
}
