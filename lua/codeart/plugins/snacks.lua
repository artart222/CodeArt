local snacks = require("codeart.utils").safe_require("snacks")
if not snacks then
  return
end

local disable_plugins = require("codeart.settings").disable_plugins
local config = require("codeart.settings").config

-- Zen (and zoom) and the big-file guard are on by default. Smooth scrolling
-- stays off unless the user sets disable_plugins.smooth_scroll = false. Other
-- snacks modules stay off unless enabled via config.snacks.
local snacks_config = {
  zen = { enabled = true },
  scroll = {
    enabled = not disable_plugins.smooth_scroll,
    -- Shorter leftover when a key is held (typematic). delay covers a typical
    -- macOS "delay until repeat"; total is about one frame after release.
    animate_repeat = {
      delay = 300,
      duration = { step = 5, total = 15 },
    },
  },
}

-- Big files (config.bigfile): see lua/codeart/bigfile.lua. A user's
-- config.snacks.bigfile is merged over this below.
snacks_config.bigfile = require("codeart.bigfile").snacks_opts()

-- config.picker = "snacks": CodeArt's find/git/colorscheme maps use the
-- snacks picker. It also takes over vim.ui.select (see
-- codeart.picker.setup_ui_select) unless config.snacks.picker.ui_select = false.
if require("codeart.picker").backend() == "snacks" then
  snacks_config.picker = { enabled = true }
end

if config.snacks then
  snacks_config = vim.tbl_deep_extend("force", snacks_config, config.snacks)
end

-- The disable flag wins over a config.snacks.scroll.enabled override.
-- Remote tuning (docs/remote.md, "Slow links") turns it off in SSH sessions.
if disable_plugins.smooth_scroll or require("codeart.remote").smooth_scroll_off() then
  snacks_config.scroll = snacks_config.scroll or {}
  snacks_config.scroll.enabled = false
end

snacks.setup(snacks_config)

if snacks_config.scroll and snacks_config.scroll.enabled then
  -- snacks.setup() normally starts scroll on UIEnter. If setup runs after
  -- VimEnter (VeryLazy) that already happened; if it runs earlier (tests, or
  -- a TZ/zen keymap before UIEnter), enable it now. enable() is a no-op
  -- when already started.
  if not snacks.scroll.enabled then
    snacks.scroll.enable()
  end
  require("codeart.scroll").setup(snacks_config.scroll)
end
