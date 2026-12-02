-- Rust: rust-analyzer started by rustaceanvim (runnables, debuggables,
-- macro expansion, :RustLsp), rustfmt (comes with rustup, not Mason) and
-- codelldb for debugging. Needs a Rust toolchain (cargo) on PATH.
--
-- rustaceanvim owns rust-analyzer, so neither CodeArt nor mason-lspconfig
-- start it (lsp_managed). Its options are in lua/codeart/plugins/rustaceanvim.lua;
-- config.rustaceanvim in codeart_settings.lua is merged over them.

return {
  name = "rust",
  description = "Rust",
  filetypes = { "rust" },
  lsp = {},
  lsp_managed = { rust_analyzer = "rustaceanvim" },
  formatters_by_ft = { rust = { "rustfmt" } },
  linters_by_ft = {}, -- rust-analyzer runs cargo check
  treesitter = { "rust", "toml" },
  dap = function(dap)
    local util = require("codeart.languages.util")
    util.codelldb(dap)
    util.set_configs(dap, { "rust" }, {
      {
        type = "codelldb",
        request = "launch",
        name = "Launch (target/debug/...)",
        program = function()
          return util.ask_program("target/debug/")
        end,
        cwd = "${workspaceFolder}",
        stopOnEntry = false,
      },
    })
  end,
  plugins = {
    {
      "mrcjkb/rustaceanvim",
      version = "^9",
      -- rustaceanvim loads itself for Rust buffers (ftplugin); lazy.nvim must
      -- not delay it.
      lazy = false,
      init = function()
        require("codeart.plugins.rustaceanvim")
      end,
    },
  },
  -- cargo test through rust-analyzer's runnables; debugging uses codelldb.
  test = function()
    return require("rustaceanvim.neotest")
  end,
  mason = {
    { "rust-analyzer", needs = "cargo" },
    "codelldb",
  },
}
