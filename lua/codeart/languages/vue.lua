-- Vue: the official Vue language server (vue_ls) for templates and styles,
-- with vtsls and the Vue TypeScript plugin for the script blocks ("hybrid
-- mode"), prettier for formatting and ESLint through the web pack's server.
-- Debugging and tests (Vitest, Jest) come from the web pack: turn both on,
-- `languages = { "web", "vue" }`. Needs Node.js.

local ts_fts = { "javascript", "javascriptreact", "typescript", "typescriptreact", "vue" }

return {
  name = "vue",
  description = "Vue single-file components",
  filetypes = { "vue" },
  lsp = { "vue_ls", "vtsls" },
  lsp_config = {
    vtsls = {
      filetypes = ts_fts,
      -- Point vtsls at the TypeScript plugin that ships with Mason's
      -- vue-language-server (looked up when vtsls starts, not at startup).
      before_init = function(_, config)
        local root = require("codeart.languages.install").package_path("vue-language-server")
        if not root then
          return
        end
        config.settings = config.settings or {}
        config.settings.vtsls = config.settings.vtsls or {}
        config.settings.vtsls.tsserver = config.settings.vtsls.tsserver or {}
        local plugins = config.settings.vtsls.tsserver.globalPlugins or {}
        for _, p in ipairs(plugins) do
          if p.name == "@vue/typescript-plugin" then
            return
          end
        end
        plugins[#plugins + 1] = {
          name = "@vue/typescript-plugin",
          location = vim.fs.joinpath(root, "node_modules", "@vue", "language-server"),
          languages = { "vue" },
          configNamespace = "typescript",
          enableForWorkspaceTypeScriptVersions = true,
        }
        config.settings.vtsls.tsserver.globalPlugins = plugins
      end,
    },
  },
  formatters_by_ft = { vue = { "prettier" } },
  linters_by_ft = {}, -- the web pack's ESLint server lints .vue files too
  treesitter = { "vue", "typescript", "javascript", "html", "css", "scss" },
  mason = {
    { "vue-language-server", needs = "npm" },
    { "vtsls", needs = "npm" },
    { "prettier", needs = "npm" },
  },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md). package.json
  -- scripts (vite dev, build, ...) come from overseer itself.
  run = {
    {
      name = "vue-tsc --noEmit",
      root = { "package.json" },
      needs = "npx",
      cmd = { "npx", "--no-install", "vue-tsc", "--noEmit" },
      tags = { "BUILD" },
      when = function(ctx)
        return vim.uv.fs_stat(vim.fs.joinpath(ctx.root, "node_modules", ".bin", "vue-tsc")) ~= nil
      end,
      desc = "Type-check the project's .vue and .ts files",
    },
  },
}
