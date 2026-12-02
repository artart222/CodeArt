-- Go: gopls, goimports + gofumpt for formatting, delve for debugging.
-- Mason builds these with `go install`, so Go must be on PATH.

return {
  name = "go",
  description = "Go",
  filetypes = { "go", "gomod", "gosum", "gowork", "gotmpl" },
  lsp = { "gopls" },
  -- gopls sends no inlay hints unless they are listed.
  lsp_config = {
    gopls = {
      settings = {
        gopls = {
          hints = {
            parameterNames = true,
            compositeLiteralFields = true,
            constantValues = true,
            functionTypeParameters = true,
          },
        },
      },
    },
  },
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
  -- go test; debugging a test runs it under the delve adapter above.
  test_plugins = { { "fredrikaverpil/neotest-golang", version = "*" } },
  test = function()
    return require("codeart.languages.util").neotest_adapter("neotest-golang", {
      dap_mode = "manual",
      dap_manual_config = { type = "delve", name = "Debug test", request = "launch", mode = "test" },
    })
  end,
  mason = {
    { "gopls", needs = "go" },
    { "goimports", needs = "go" },
    { "gofumpt", needs = "go" },
    { "delve", needs = "go" },
  },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md). Tests also run
  -- from :CodeArtTest.
  run = {
    { name = "go build ./...", root = { "go.mod" }, cmd = { "go", "build", "./..." }, tags = { "BUILD" } },
    { name = "go run .", root = { "go.mod" }, cmd = { "go", "run", "." }, cwd = "file", tags = { "RUN" } },
    { name = "go test ./...", root = { "go.mod" }, cmd = { "go", "test", "./..." }, tags = { "TEST" } },
    { name = "go vet ./...", root = { "go.mod" }, cmd = { "go", "vet", "./..." } },
    {
      name = "go run $FILE",
      filetypes = { "go" },
      cmd = { "go", "run", "$FILE" },
      tags = { "RUN" },
      when = function(ctx)
        return not require("codeart.run_templates").find_root({ "go.mod" }, ctx.dir)
      end,
    },
  },
}
