-- Markdown: marksman (links, headings, references) and markdownlint-cli2.
-- Neovim already ships the markdown treesitter parsers.

return {
  name = "markdown",
  description = "Markdown",
  filetypes = { "markdown" },
  lsp = { "marksman" },
  formatters_by_ft = {},
  linters_by_ft = { markdown = { "markdownlint-cli2" } },
  treesitter = { "markdown", "markdown_inline" },
  mason = {
    "marksman",
    { "markdownlint-cli2", needs = "npm" },
  },
}
