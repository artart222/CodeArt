-- C#: roslyn-language-server (the server behind VS Code's C# extension),
-- CSharpier for formatting and netcoredbg for debugging (set up by
-- mason-nvim-dap). Needs the .NET SDK (dotnet) on PATH.

return {
  name = "csharp",
  description = "C#",
  filetypes = { "cs" },
  lsp = { "roslyn_ls" },
  formatters_by_ft = { cs = { "csharpier" } },
  linters_by_ft = {}, -- the language server reports analyzer diagnostics
  treesitter = { "c_sharp" },
  -- neotest-vstest (the successor neotest-dotnet points to): any test
  -- framework through the dotnet SDK's test platform. Options go in
  -- vim.g.neotest_vstest.
  test_plugins = { { "Nsidorenco/neotest-vstest" } },
  test = function()
    return require("codeart.languages.util").neotest_adapter("neotest-vstest")
  end,
  mason = {
    { "roslyn-language-server", needs = "dotnet" },
    { "csharpier", needs = "dotnet" },
    "netcoredbg",
  },
}
