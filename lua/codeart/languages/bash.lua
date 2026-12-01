-- Bash and sh: bash-language-server (uses shellcheck for diagnostics),
-- shfmt for formatting and bash-debug-adapter (set up by mason-nvim-dap).

return {
  name = "bash",
  description = "Bash and sh",
  filetypes = { "sh", "bash" },
  lsp = { "bashls" },
  formatters_by_ft = { sh = { "shfmt" }, bash = { "shfmt" } },
  linters_by_ft = {}, -- bash-language-server runs shellcheck
  treesitter = { "bash" },
  mason = {
    { "bash-language-server", needs = "npm" },
    "shellcheck",
    "shfmt",
    { "bash-debug-adapter", needs = "node" },
  },
}
