-- Ruby: ruby-lsp (Shopify's server: completion, go to definition, and
-- formatting and diagnostics with the project's RuboCop or Standard when the
-- Gemfile has one) and rdbg (the debug gem) for debugging. Needs Ruby; Mason
-- installs both with gem.

local function rdbg_adapter(cb, config)
  if config.request == "attach" then
    cb({ type = "server", host = config.host or "127.0.0.1", port = config.port or 12345 })
    return
  end
  local rdbg = require("codeart.languages.install").bin("rdbg") or "rdbg"
  local args = { "--open", "--port", "${port}", "-c", "--" }
  vim.list_extend(args, config.command or { "ruby" })
  vim.list_extend(args, config.script and { config.script } or {})
  vim.list_extend(args, config.args or {})
  cb({
    type = "server",
    host = "127.0.0.1",
    port = "${port}",
    executable = { command = rdbg, args = args, cwd = config.cwd },
    options = { source_filetype = "ruby" },
  })
end

return {
  name = "ruby",
  description = "Ruby",
  filetypes = { "ruby", "eruby" },
  lsp = { "ruby_lsp" },
  -- ruby-lsp formats with the project's RuboCop, Standard or Syntax Tree.
  formatters_by_ft = {},
  linters_by_ft = {}, -- ruby-lsp reports RuboCop's diagnostics
  treesitter = { "ruby", "embedded_template" },
  dap = function(dap)
    if not dap.adapters.ruby then
      dap.adapters.ruby = rdbg_adapter
    end
    require("codeart.languages.util").set_configs(dap, { "ruby" }, {
      { type = "ruby", request = "launch", name = "Launch file", script = "${file}", cwd = "${workspaceFolder}" },
      {
        type = "ruby",
        request = "launch",
        name = "Launch file with bundle exec",
        command = { "bundle", "exec", "ruby" },
        script = "${file}",
        cwd = "${workspaceFolder}",
      },
      {
        type = "ruby",
        request = "launch",
        name = "RSpec current file",
        command = { "bundle", "exec", "rspec" },
        script = "${file}",
        cwd = "${workspaceFolder}",
      },
      { type = "ruby", request = "attach", name = "Attach to rdbg (port 12345)", port = 12345 },
    })
  end,
  -- RSpec (*_spec.rb), with `bundle exec` in a Bundler project. Minitest
  -- runs from the Rakefile's tasks (`rake test`); neotest-minitest counted
  -- results wrongly on the test fixture, so it is not included.
  test_plugins = { { "olimorris/neotest-rspec" } },
  test = function()
    return require("codeart.languages.util").neotest_adapter("neotest-rspec", {})
  end,
  mason = {
    { "ruby-lsp", needs = "gem" },
    { "rdbg", needs = "gem" },
  },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md). Rakefile tasks
  -- come from overseer itself.
  run = (function()
    local function bundled(ctx)
      return ctx.root and vim.uv.fs_stat(vim.fs.joinpath(ctx.root, "Gemfile")) ~= nil
    end
    return {
      {
        name = "ruby $FILE",
        filetypes = { "ruby" },
        tags = { "RUN" },
        cmd = { "ruby", "$FILE" },
      },
      { name = "bundle install", root = { "Gemfile" }, cmd = { "bundle", "install" }, tags = { "BUILD" } },
      {
        name = "rspec",
        root = { ".rspec" },
        cmd = function(ctx)
          return bundled(ctx) and { "bundle", "exec", "rspec" } or { "rspec" }
        end,
        tags = { "TEST" },
      },
      {
        name = "rails server",
        root = { "Gemfile" },
        cmd = { "ruby", "bin/rails", "server" },
        tags = { "RUN" },
        when = function(ctx)
          return vim.uv.fs_stat(vim.fs.joinpath(ctx.root, "bin", "rails")) ~= nil
        end,
      },
    }
  end)(),
}
