-- SQL: sqls (completion from a live database, and running queries) and
-- sqruff (a fast SQL linter and formatter in one binary) as language
-- servers. sqruff formats only in projects with a .sqruff file, because SQL
-- styles and dialects differ so much. vim-dadbod and vim-dadbod-ui give a
-- database browser (:DBUI) for running queries. sqls needs Go to install.

return {
  name = "sql",
  description = "SQL",
  filetypes = { "sql", "mysql", "plsql" },
  -- sqls connects to the databases in its config.yml (see docs/language-packs.md).
  lsp = { "sqls", "sqruff" },
  formatters_by_ft = { sql = { "sqruff" } },
  formatters = { sqruff = { require_cwd = true } },
  linters_by_ft = {}, -- sqruff's language server reports the lint diagnostics
  treesitter = { "sql" },
  plugins = {
    {
      "kristijanhusak/vim-dadbod-ui",
      dependencies = { { "tpope/vim-dadbod", lazy = true } },
      cmd = { "DBUI", "DBUIToggle", "DBUIAddConnection", "DBUIFindBuffer" },
      init = function()
        vim.g.db_ui_use_nerd_fonts = 1
        vim.g.db_ui_save_location = vim.fs.joinpath(vim.fn.stdpath("data"), "db_ui")
      end,
    },
  },
  mason = {
    { "sqls", needs = "go" },
    "sqruff",
  },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md).
  run = {
    {
      name = "sqruff lint $FILE",
      cmd = { "sqruff", "lint", "$FILE" },
      filetypes = { "sql" },
    },
    {
      name = "sqlite3 :memory: < $FILE",
      cmd = { "sqlite3", "-bail", ":memory:", '.read "$FILE"' },
      filetypes = { "sql" },
      desc = "Run the file in an in-memory SQLite database",
    },
    {
      name = "psql -f $FILE",
      cmd = function(ctx)
        local url = vim.env.DATABASE_URL
        if url and url:match("^postgres") then
          return { "psql", url, "-v", "ON_ERROR_STOP=1", "-f", ctx.file }
        end
        return { "psql", "-v", "ON_ERROR_STOP=1", "-f", ctx.file }
      end,
      filetypes = { "sql" },
      needs = "psql",
      when = function()
        return (vim.env.PGDATABASE or "") ~= "" or (vim.env.DATABASE_URL or ""):match("^postgres") ~= nil
      end,
      desc = "Run the file with psql ($DATABASE_URL or $PGDATABASE)",
    },
  },
}
