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
  mason = {
    { "roslyn-language-server", needs = "dotnet" },
    { "csharpier", needs = "dotnet" },
    "netcoredbg",
  },
}
