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

-- One-time notice, remembered across sessions by a marker in the state dir
-- (the scheme the removed 2.x compat module used).
local function notify_once(key, msg)
  local dir = vim.fs.joinpath(vim.fn.stdpath("state"), "codeart", "notices")
  local marker = vim.fs.joinpath(dir, key)
  if vim.uv.fs_stat(marker) then
    return
  end
  vim.fn.mkdir(dir, "p")
  local fd = io.open(marker, "w")
  if fd then
    fd:write(os.date("%Y-%m-%d %H:%M:%S") .. "\n")
    fd:close()
  end
  vim.schedule(function()
    vim.notify(msg, vim.log.levels.WARN, { title = "CodeArt" })
  end)
end

notify_once(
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
