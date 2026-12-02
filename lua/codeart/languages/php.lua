-- PHP: phpactor (completion, go to definition, refactoring; free and open
-- source), php-cs-fixer or Laravel Pint for formatting, and Xdebug through
-- php-debug-adapter. Needs PHP (and Node.js for the debug adapter).

local function project_has(ctx_root, names)
  for _, name in ipairs(names) do
    if vim.uv.fs_stat(vim.fs.joinpath(ctx_root, name)) then
      return true
    end
  end
  return false
end

return {
  name = "php",
  description = "PHP",
  filetypes = { "php" },
  lsp = { "phpactor" },
  -- Pint in Laravel projects (vendor/bin/pint or pint.json), php-cs-fixer in
  -- projects with its config; elsewhere phpactor formats.
  formatters_by_ft = { php = { "pint", "php_cs_fixer" } },
  formatters = {
    pint = {
      condition = function(_, ctx)
        local root = vim.fs.root(ctx.dirname, { "composer.json", ".git" })
        return root ~= nil and project_has(root, { "pint.json", "vendor/bin/pint" })
      end,
    },
    php_cs_fixer = {
      condition = function(_, ctx)
        return vim.fs.root(ctx.dirname, { ".php-cs-fixer.php", ".php-cs-fixer.dist.php" }) ~= nil
      end,
    },
  },
  linters_by_ft = {}, -- phpactor reports diagnostics; phpstan is a run template
  treesitter = { "php", "phpdoc" },
  -- Xdebug: mason-nvim-dap sets up php-debug-adapter ("Listen for Xdebug" on
  -- port 9003); this covers disable_plugins.mason_nvim_dap = true.
  dap = function(dap)
    if not dap.adapters.php then
      local adapter = require("codeart.languages.install").bin("php-debug-adapter")
      if adapter then
        dap.adapters.php = { type = "executable", command = adapter, args = {} }
      end
    end
    require("codeart.languages.util").set_configs(dap, { "php" }, {
      { type = "php", request = "launch", name = "Listen for Xdebug", port = 9003 },
      {
        type = "php",
        request = "launch",
        name = "Launch file (Xdebug)",
        program = "${file}",
        cwd = "${fileDirname}",
        port = 0,
        runtimeArgs = { "-dxdebug.start_with_request=yes" },
        env = { XDEBUG_MODE = "debug,develop", XDEBUG_CONFIG = "client_port=${port}" },
      },
    })
  end,
  -- PHPUnit (vendor/bin/phpunit in the project).
  test_plugins = { { "olimorris/neotest-phpunit" } },
  test = function()
    return require("codeart.languages.util").neotest_adapter("neotest-phpunit", {})
  end,
  mason = {
    { "phpactor", needs = "php" },
    { "php-cs-fixer", needs = "php" },
    { "php-debug-adapter", needs = "node" },
  },
  -- Run templates (<leader>R, :CodeArtRun; docs/running.md). composer.json
  -- scripts come from overseer itself.
  run = {
    { name = "php $FILE", cmd = { "php", "$FILE" }, filetypes = { "php" }, tags = { "RUN" } },
    { name = "composer install", root = { "composer.json" }, cmd = { "composer", "install" }, tags = { "BUILD" } },
    {
      name = "phpunit",
      root = { "phpunit.xml", "phpunit.xml.dist" },
      cmd = { "php", "$ROOT/vendor/bin/phpunit" },
      tags = { "TEST" },
      when = function(ctx)
        return vim.uv.fs_stat(vim.fs.joinpath(ctx.root, "vendor", "bin", "phpunit")) ~= nil
      end,
    },
    {
      name = "phpstan analyse",
      root = { "phpstan.neon", "phpstan.neon.dist", "phpstan.dist.neon" },
      cmd = { "php", "$ROOT/vendor/bin/phpstan", "analyse", "--no-progress", "--error-format=raw" },
      when = function(ctx)
        return vim.uv.fs_stat(vim.fs.joinpath(ctx.root, "vendor", "bin", "phpstan")) ~= nil
      end,
    },
    { name = "php artisan serve", root = { "artisan" }, cmd = { "php", "artisan", "serve" }, tags = { "RUN" } },
  },
}
