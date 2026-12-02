-- rustaceanvim options (vim.g.rustaceanvim), set before it loads. A function,
-- so nothing here runs until the first Rust buffer.
vim.g.rustaceanvim = function()
  local install = require("codeart.languages.install")
  local opts = {
    server = {
      -- Mason's rust-analyzer when it is installed; otherwise the one on PATH
      -- (rustup component add rust-analyzer).
      cmd = function()
        return { install.bin("rust-analyzer") or "rust-analyzer" }
      end,
      capabilities = require("codeart.utils").is_plugin_installed("blink.cmp")
          and require("blink.cmp").get_lsp_capabilities()
        or nil,
    },
    tools = {
      -- Test runnables from :RustLsp testables go through neotest when it is on.
      test_executor = not require("codeart.settings").disable_plugins.neotest and "neotest" or nil,
    },
  }
  local codelldb = install.bin("codelldb")
  if codelldb then
    opts.dap = {
      adapter = {
        type = "server",
        port = "${port}",
        executable = { command = codelldb, args = { "--port", "${port}" } },
        name = "codelldb",
      },
    }
  end
  local user = require("codeart.settings").config.rustaceanvim
  if type(user) == "function" then
    user = user()
  end
  return vim.tbl_deep_extend("force", opts, type(user) == "table" and user or {})
end
