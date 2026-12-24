-- Lua: lua-language-server, stylua (only in projects with a stylua.toml or
-- .stylua.toml, so files elsewhere keep their style) and local-lua-debugger
-- for debugging Lua scripts (needs Node.js, and luajit or lua 5.1-5.4 on PATH).
-- The default pack: it is what `languages` uses when you do not set it.
--
-- Option (config.language_packs.lua, docs/language-packs.md#lua):
--   lsp  "lua_ls" (default) or "emmylua_ls" (EmmyLuaLs, written in Rust).
--        Only the one picked is installed and started.

local util = require("codeart.languages.util")

-- Anything but "emmylua_ls" means lua_ls (the settings check reports it).
local emmylua = util.option("lua", "lsp") == "emmylua_ls"

return {
  name = "lua",
  description = "Lua",
  filetypes = { "lua" },
  lsp = { emmylua and "emmylua_ls" or "lua_ls" },
  -- mason-lspconfig would also start stylua as a language server; CodeArt
  -- runs it through conform.nvim instead. If both Lua servers are installed
  -- (after switching), it must not start the one that was not picked either.
  lsp_exclude = { "stylua", emmylua and "lua_ls" or "emmylua_ls" },
  -- lua-language-server only sends inlay hints when asked to. emmylua_ls
  -- sends them (and code lens) by default in nvim-lspconfig's config.
  lsp_config = not emmylua and {
    lua_ls = { settings = { Lua = { hint = { enable = true } } } },
  } or nil,
  formatters_by_ft = { lua = { "stylua" } },
  formatters = { stylua = { require_cwd = true } },
  linters_by_ft = {}, -- the language server reports the diagnostics
  treesitter = { "lua", "luadoc", "luap" },
  dap = function(dap)
    if not dap.adapters["local-lua"] then
      local install = require("codeart.languages.install")
      local root = install.package_path("local-lua-debugger-vscode")
      local adapter = root and vim.fs.joinpath(root, "extension", "extension", "debugAdapter.js")
      if adapter and vim.uv.fs_stat(adapter) then
        dap.adapters["local-lua"] = {
          type = "executable",
          command = "node",
          args = { adapter },
          enrich_config = function(config, on_config)
            if not config.extensionPath then
              config = vim.deepcopy(config)
              config.extensionPath = vim.fs.joinpath(root, "extension")
            end
            on_config(config)
          end,
        }
      end
    end
    if not dap.configurations.lua then
      dap.configurations.lua = {
        {
          type = "local-lua",
          request = "launch",
          name = "Launch file (Lua)",
          cwd = "${workspaceFolder}",
          program = {
            -- LuaJIT first: the debugger does not run on Lua 5.5 yet.
            lua = vim.fn.executable("luajit") == 1 and "luajit" or "lua",
            file = "${file}",
          },
          args = {},
        },
      }
    end
  end,
  -- plenary.nvim busted-style tests (describe/it in *_spec.lua), the usual
  -- way to test Neovim plugins.
  test_plugins = { { "nvim-neotest/neotest-plenary" } },
  test = function()
    return require("codeart.languages.util").neotest_adapter("neotest-plenary")
  end,
  mason = {
    emmylua and "emmylua_ls" or "lua-language-server",
    "stylua",
    { "local-lua-debugger-vscode", needs = "node" },
  },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md). `nvim -l`
  -- runs a Lua file with Neovim's LuaJIT (vim.* available).
  run = {
    { name = "nvim -l $FILE", cmd = { "nvim", "-l", "$FILE" }, filetypes = { "lua" }, tags = { "RUN" } },
    { name = "lua $FILE", cmd = { "lua", "$FILE" }, filetypes = { "lua" } },
    { name = "stylua --check .", root = { "stylua.toml", ".stylua.toml" }, cmd = { "stylua", "--check", "." } },
    { name = "busted", root = { ".busted" }, cmd = { "busted" }, tags = { "TEST" } },
    { name = "luarocks make", root = { "*.rockspec" }, cmd = { "luarocks", "make" }, tags = { "BUILD" } },
  },
}
