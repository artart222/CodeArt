-- Neovim 0.13 replaced netrw with a built-in directory browser
-- (runtime/plugin/dir.lua). Turn it off the way lazy.nvim's
-- disabled_plugins turns netrw off, so opening a folder keeps the
-- Neovim 0.12 behavior (neo-tree for "nvim ."). Older versions ignore it.
vim.g.loaded_nvim_dir_plugin = true

-- Neovim 0.13 deprecated vim.F.if_nil (renamed to vim.nonnil, removed in
-- 0.15). Plugins that still call it make Neovim print a deprecation warning.
-- Point it at vim.nonnil, which does the same thing, until those plugins
-- stop using it. Neovim 0.12 has no vim.nonnil and is left unchanged.
if vim.nonnil and vim.F and vim.F.if_nil then
  vim.F.if_nil = vim.nonnil
end

-- Sourcing config files.
local utils = require("codeart.utils")
if not utils.has_minimum_version() then
  utils.notify_neovim_too_old()
  return
end

-- Load user/settings.lua merged over the defaults before anything reads
-- require("codeart.settings") (schema v3 default; auto-converts v2 in memory).
require("codeart.user_config").setup()
require("codeart.deprecations").setup()
require("codeart.remote").setup()

require("codeart.options")
require("codeart.maps")
require("codeart.plugins")
require("codeart.theme")
require("codeart.settings").config.other_configs()
require("codeart.theme").apply_colorscheme(require("codeart.settings").config.colorscheme)
-- user/keymaps.lua and user/autocmds.lua, after everything of CodeArt's.
require("codeart.user_config").load_after()
