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
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md).
  run = {
    { name = "mkdocs build", root = { "mkdocs.yml", "mkdocs.yaml" }, cmd = { "mkdocs", "build" }, tags = { "BUILD" } },
    { name = "mkdocs serve", root = { "mkdocs.yml", "mkdocs.yaml" }, cmd = { "mkdocs", "serve" }, tags = { "RUN" } },
    -- Zensical (the successor of Material for MkDocs) also reads mkdocs.yml.
    {
      name = "zensical build",
      root = { "zensical.toml", "mkdocs.yml", "mkdocs.yaml" },
      cmd = { "zensical", "build" },
      tags = { "BUILD" },
    },
    {
      name = "zensical serve",
      root = { "zensical.toml", "mkdocs.yml", "mkdocs.yaml" },
      cmd = { "zensical", "serve" },
      tags = { "RUN" },
    },
    {
      name = "pandoc $FILE to HTML",
      filetypes = { "markdown" },
      cmd = { "pandoc", "$FILE", "--standalone", "-o", "$STEM.html" },
    },
  },
}
