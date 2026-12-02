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
    -- mason-nvim-dap registers netcoredbg as the "coreclr" adapter;
    -- neotest-vstest looks for "netcoredbg" unless told otherwise.
    vim.g.neotest_vstest = vim.tbl_deep_extend("keep", vim.g.neotest_vstest or {}, {
      dap_settings = { type = "coreclr" },
    })
    return require("codeart.languages.util").neotest_adapter("neotest-vstest")
  end,
  mason = {
    { "roslyn-language-server", needs = "dotnet" },
    { "csharpier", needs = "dotnet" },
    "netcoredbg",
  },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md).
  run = {
    {
      name = "dotnet build",
      root = { "*.sln", "*.slnx", "*.csproj" },
      cmd = { "dotnet", "build" },
      tags = { "BUILD" },
    },
    {
      name = "dotnet run",
      root = { "*.csproj" },
      cmd = { "dotnet", "run" },
      tags = { "RUN" },
    },
    {
      name = "dotnet test",
      root = { "*.sln", "*.slnx", "*.csproj" },
      cmd = { "dotnet", "test" },
      tags = { "TEST" },
    },
    {
      name = "dotnet clean",
      root = { "*.sln", "*.slnx", "*.csproj" },
      cmd = { "dotnet", "clean" },
      tags = { "CLEAN" },
    },
  },
}
