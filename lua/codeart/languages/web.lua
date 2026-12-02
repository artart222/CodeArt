-- Web: JavaScript, TypeScript (and JSX/TSX), HTML, CSS/SCSS and JSON.
-- vtsls for JS/TS, the VS Code HTML, CSS, JSON and ESLint servers, prettier
-- for formatting (a project's own prettier in node_modules wins), JSON
-- schemas from SchemaStore, and js-debug (VS Code's JavaScript debugger) for Node.js. Needs Node.js.

local prettier_fts = {
  "javascript",
  "javascriptreact",
  "typescript",
  "typescriptreact",
  "html",
  "css",
  "scss",
  "json",
  "jsonc",
}

local formatters_by_ft = {}
for _, ft in ipairs(prettier_fts) do
  formatters_by_ft[ft] = { "prettier" }
end

local js_fts = { "javascript", "javascriptreact", "typescript", "typescriptreact" }

return {
  name = "web",
  description = "JavaScript, TypeScript, HTML, CSS and JSON",
  filetypes = prettier_fts,
  lsp = { "vtsls", "html", "cssls", "jsonls", "eslint" },
  -- vtsls sends no inlay hints unless they are turned on.
  lsp_config = {
    vtsls = {
      settings = (function()
        local hints = {
          parameterNames = { enabled = "literals" },
          parameterTypes = { enabled = true },
          variableTypes = { enabled = false },
          propertyDeclarationTypes = { enabled = true },
          functionLikeReturnTypes = { enabled = true },
          enumMemberValues = { enabled = true },
        }
        return { typescript = { inlayHints = hints }, javascript = { inlayHints = vim.deepcopy(hints) } }
      end)(),
    },
    -- JSON schemas from SchemaStore (package.json, tsconfig.json, GitHub
    -- workflows, ...). Schemas or settings of your own in config.lsp.jsonls win.
    jsonls = {
      -- After start, so SchemaStore.nvim loads only when jsonls runs.
      on_init = function(client)
        if require("codeart.settings").disable_plugins.schemastore then
          return
        end
        local ok, schemastore = pcall(require, "schemastore")
        if not ok then
          return
        end
        client.settings = client.settings or {}
        local json = client.settings.json or {}
        client.settings.json = json
        if json.schemas == nil then
          json.schemas = schemastore.json.schemas()
        end
        if json.validate == nil then
          json.validate = { enable = true }
        end
        client:notify("workspace/didChangeConfiguration", { settings = client.settings })
      end,
    },
  },
  plugins = { { "b0o/SchemaStore.nvim", lazy = true, disable_plugin = "schemastore" } },
  formatters_by_ft = formatters_by_ft,
  linters_by_ft = {}, -- the ESLint language server lints projects with an ESLint config
  treesitter = { "javascript", "typescript", "tsx", "jsdoc", "html", "css", "scss", "json" },
  dap = function(dap)
    if not dap.adapters["pwa-node"] then
      local adapter = require("codeart.languages.install").bin("js-debug-adapter")
      if adapter then
        dap.adapters["pwa-node"] = {
          type = "server",
          host = "localhost",
          port = "${port}",
          executable = { command = adapter, args = { "${port}" } },
        }
      end
    end
    -- VS Code launch.json files use "node"; point it at the same adapter.
    if not dap.adapters.node and dap.adapters["pwa-node"] then
      dap.adapters.node = function(cb, config)
        if config.type == "node" then
          config.type = "pwa-node"
        end
        local a = dap.adapters["pwa-node"]
        if type(a) == "function" then
          a(cb, config)
        else
          cb(a)
        end
      end
    end
    for _, ft in ipairs(js_fts) do
      if not dap.configurations[ft] then
        dap.configurations[ft] = {
          {
            type = "pwa-node",
            request = "launch",
            name = "Launch file (Node.js)",
            program = "${file}",
            cwd = "${workspaceFolder}",
          },
          {
            type = "pwa-node",
            request = "attach",
            name = "Attach to a Node.js process",
            processId = function()
              return require("dap.utils").pick_process({ filter = "node" })
            end,
            cwd = "${workspaceFolder}",
          },
        }
      end
    end
  end,
  -- Jest and Vitest. Each adapter only claims files in projects that list
  -- its runner in package.json, so both can be on.
  test_plugins = { { "nvim-neotest/neotest-jest" }, { "marilari88/neotest-vitest" } },
  test = function()
    local util = require("codeart.languages.util")
    return {
      util.neotest_adapter("neotest-jest", {
        -- neotest-jest's own lookup calls vim.fn.glob, which errors in the
        -- async context it runs in (E5560); vim.fs.find works there.
        jestConfigFile = function(file)
          local found = vim.fs.find(
            { "jest.config.ts", "jest.config.js", "jest.config.mjs", "jest.config.cjs", "jest.config.json" },
            { upward = true, path = vim.fs.dirname(file) }
          )[1]
          return found or "jest.config.js"
        end,
      }),
      util.neotest_adapter("neotest-vitest", {}),
    }
  end,
  mason = {
    { "vtsls", needs = "npm" },
    { "html-lsp", needs = "npm" },
    { "css-lsp", needs = "npm" },
    { "json-lsp", needs = "npm" },
    { "eslint-lsp", needs = "npm" },
    { "prettier", needs = "npm" },
    { "js-debug-adapter", needs = "node" },
  },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md). package.json
  -- scripts (npm, yarn, pnpm, bun) and deno tasks come from overseer
  -- itself. Node.js 22.18+ runs TypeScript files directly.
  run = {
    {
      name = "node $FILE",
      cmd = { "node", "$FILE" },
      filetypes = { "javascript", "typescript" },
      tags = { "RUN" },
    },
    {
      name = "tsc --noEmit",
      root = { "tsconfig.json" },
      needs = "npx",
      cmd = { "npx", "--no-install", "tsc", "--noEmit" },
      when = function(ctx)
        return vim.uv.fs_stat(vim.fs.joinpath(ctx.root, "node_modules", ".bin", "tsc")) ~= nil
      end,
    },
  },
}
