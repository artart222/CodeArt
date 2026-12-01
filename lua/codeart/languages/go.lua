-- Go: gopls, goimports + gofumpt for formatting, delve for debugging.
-- Mason builds these with `go install`, so Go must be on PATH.

return {
  name = "go",
  description = "Go",
  filetypes = { "go", "gomod", "gosum", "gowork", "gotmpl" },
  lsp = { "gopls" },
  formatters_by_ft = { go = { "goimports", "gofumpt" } },
  linters_by_ft = {}, -- gopls reports vet and staticcheck-style diagnostics
  treesitter = { "go", "gomod", "gosum", "gowork" },
  dap = function(dap)
    if not dap.adapters.delve then
      local dlv = require("codeart.languages.install").bin("dlv")
      if dlv then
        dap.adapters.delve = {
          type = "server",
          port = "${port}",
          executable = { command = dlv, args = { "dap", "-l", "127.0.0.1:${port}" } },
        }
      end
    end
    require("codeart.languages.util").set_configs(dap, { "go" }, {
      { type = "delve", name = "Debug package", request = "launch", program = "${fileDirname}" },
      { type = "delve", name = "Debug file", request = "launch", program = "${file}" },
      { type = "delve", name = "Debug test (package)", request = "launch", mode = "test", program = "${fileDirname}" },
    })
  end,
  mason = {
    { "gopls", needs = "go" },
    { "goimports", needs = "go" },
    { "gofumpt", needs = "go" },
    { "delve", needs = "go" },
  },
}
