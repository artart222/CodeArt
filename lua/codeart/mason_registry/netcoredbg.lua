-- mason-org's netcoredbg package (registry+v1), with the osx-arm64 build of
-- the same release for darwin_arm64. Keep the version in step with
-- mason-org's registry (and check that the release has the arm64 zip).
return {
  name = "netcoredbg",
  description = "NetCoreDbg is a managed code debugger with MI interface for CoreCLR. "
    .. "(CodeArt: the osx-arm64 build on Apple silicon.)",
  homepage = "https://github.com/Samsung/netcoredbg",
  licenses = { "MIT" },
  languages = { ".NET", "C#", "F#" },
  categories = { "DAP" },
  source = {
    id = "pkg:github/Samsung/netcoredbg@3.2.0-1092",
    asset = {
      {
        target = "darwin_arm64",
        -- Unpacked into libexec/ and started through a wrapper (exec:), not a
        -- link: netcoredbg loads libdbgshim.dylib from the folder of the path
        -- it was started as, and the wrapper is written as "netcoredbg" in
        -- the package folder, where the zip's netcoredbg/ folder would be.
        file = "netcoredbg-osx-arm64.zip:libexec/",
        bin = "exec:libexec/netcoredbg/netcoredbg",
      },
      {
        target = "darwin_x64",
        file = "netcoredbg-osx-amd64.tar.gz:libexec/",
        bin = "exec:libexec/netcoredbg/netcoredbg",
      },
      {
        target = "linux_arm64_gnu",
        file = "netcoredbg-linux-arm64.tar.gz:libexec/",
        bin = "exec:libexec/netcoredbg/netcoredbg",
      },
      {
        target = "linux_x64_gnu",
        file = "netcoredbg-linux-amd64.tar.gz:libexec/",
        bin = "exec:libexec/netcoredbg/netcoredbg",
      },
      {
        target = "win_x64",
        file = "netcoredbg-win64.zip",
        bin = "netcoredbg/netcoredbg.exe",
      },
    },
  },
  bin = {
    netcoredbg = "{{source.asset.bin}}",
  },
}
