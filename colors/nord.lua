-- CodeArt 2.3 replaced shaunsingh/nord.nvim with AlexvZyl/nordic.nvim.
-- `:colorscheme nord` (e.g. in config.other_configs) loads nordic instead, with
-- a one-time notice. Nested `:colorscheme` calls are ignored by Neovim, so the
-- target theme is loaded directly. A nord theme the user installed through
-- additional_plugins still wins (lazy.nvim skips it because this file exists).
local ok, lazy_config = pcall(require, "lazy.core.config")
local plugins = ok and lazy_config.plugins or {}

for name, plugin in pairs(plugins) do
  for _, ext in ipairs({ "lua", "vim" }) do
    local file = vim.fs.joinpath(plugin.dir, "colors", "nord." .. ext)
    if vim.uv.fs_stat(file) then
      require("lazy").load({ plugins = { name } })
      return vim.cmd.source(vim.fn.fnameescape(file))
    end
  end
end

require("codeart.compat").notify_once(
  "nord-renamed-nordic",
  "CodeArt 2.3 replaced nord.nvim with nordic.nvim, so `colorscheme nord` now loads `nordic`.\n"
    .. 'Use `vim.cmd("colorscheme nordic")` in config.other_configs to silence this notice.'
)
if plugins["nordic.nvim"] then
  require("lazy").load({ plugins = { "nordic.nvim" } })
end
local has_nordic, nordic = pcall(require, "nordic")
if not has_nordic then
  error("colorscheme nord: nordic.nvim is not available (disable_plugins.nordic?)", 0)
end
nordic.load()
