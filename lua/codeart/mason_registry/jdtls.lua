-- mason-org's jdtls package (registry+v1) with a working download URL.
-- mason-org's v1.64.0 package points at ".../snapshots/jdt-language-server-1.64.0-202610191322.tar.gz",
-- a build that does not exist (the timestamp is the one of 1.63.0), so the
-- install fails with a 404 (wget exit 8). This one downloads the 1.64.0
-- release from Eclipse's milestones folder, which keeps released builds.
-- Remove this file (and its line in init.lua) once mason-org's package
-- downloads again; keep the version in step with it until then.
local url = "https://download.eclipse.org/jdtls/milestones/1.64.0/jdt-language-server-1.64.0-202612071418.tar.gz"
local lombok = "https://projectlombok.org/downloads/lombok.jar"

return {
  name = "jdtls",
  description = "Java language server. (CodeArt: a download URL that works.)",
  homepage = "https://github.com/eclipse/eclipse.jdt.ls",
  licenses = { "EPL-2.0" },
  languages = { "Java" },
  categories = { "LSP" },
  source = {
    id = "pkg:generic/eclipse/eclipse.jdt.ls@v1.64.0",
    download = {
      {
        target = { "darwin_x64", "darwin_arm64" },
        files = { ["jdtls.tar.gz"] = url, ["lombok.jar"] = lombok },
        config = "config_mac/",
      },
      {
        target = "linux",
        files = { ["jdtls.tar.gz"] = url, ["lombok.jar"] = lombok },
        config = "config_linux/",
      },
      {
        target = "win",
        files = { ["jdtls.tar.gz"] = url, ["lombok.jar"] = lombok },
        config = "config_win/",
      },
    },
  },
  schemas = {
    lsp = "vscode:https://raw.githubusercontent.com/redhat-developer/vscode-java/master/package.json",
  },
  bin = {
    jdtls = "python:bin/jdtls",
  },
  share = {
    ["jdtls/lombok.jar"] = "lombok.jar",
    ["jdtls/plugins/"] = "plugins/",
    ["jdtls/plugins/org.eclipse.equinox.launcher.jar"] = "plugins/org.eclipse.equinox.launcher_1.8.0.v20260804-1928.jar",
    ["jdtls/config/"] = "{{source.download.config}}",
  },
  neovim = {
    lspconfig = "jdtls",
  },
}
