local dashboard = require("codeart.utils").safe_require("dashboard")
if not dashboard then
  return
end

local plugins_count = require("lazy").stats().loaded
-- Buttons open config.picker (Telescope by default).
local picker = require("codeart.picker")

local dashboard_config = {
  theme = "doom",
  hide = {
    tabline = false,
    winbar = false,
  },
  config = {
    header = {
      "                                                                             ",
      "                                                                             ",
      "    █████████               █████            █████████              █████    ",
      "   ███░░░░░███             ░░███            ███░░░░░███            ░░███     ",
      "  ███     ░░░   ██████   ███████   ██████  ░███    ░███  ████████  ███████   ",
      " ░███          ███░░███ ███░░███  ███░░███ ░███████████ ░░███░░███░░░███░    ",
      " ░███         ░███ ░███░███ ░███ ░███████  ░███░░░░░███  ░███ ░░░   ░███     ",
      " ░░███     ███░███ ░███░███ ░███ ░███░░░   ░███    ░███  ░███       ░███ ███ ",
      "  ░░█████████ ░░██████ ░░████████░░██████  █████   █████ █████      ░░█████  ",
      "   ░░░░░░░░░   ░░░░░░   ░░░░░░░░  ░░░░░░  ░░░░░   ░░░░░ ░░░░░        ░░░░░   ",
      "                                                                             ",
      "                                                                             ",
    },
    center = {
      {
        icon = "󰱼 ",
        desc = "Find File                    SPC f f",
        action = picker.dashboard_action("find_files"),
      },
      {
        icon = "󰥨 ",
        desc = "Find directory               SPC f d",
        action = picker.dashboard_action("find_directories"),
      },
      {
        icon = " ",
        desc = "Recent Files                 SPC f o",
        action = picker.dashboard_action("oldfiles"),
      },
      {
        icon = "󰺮 ",
        desc = "Find Word                    SPC f w",
        action = picker.dashboard_action("live_grep"),
      },
      {
        icon = " ",
        desc = "New File                     SPC b n",
        action = "ene | startinsert",
      },
      {
        icon = " ",
        desc = "Bookmarks                    SPC f B",
        action = picker.dashboard_action("marks"),
      },
    },
    footer = {
      "                                                                             ",
      "CodeArt Loaded " .. plugins_count .. " plugins!  ",
    },
  },
}

-- First start: point at the setup wizard while codeart_settings.lua is
-- missing or still the unedited example (:CodeArtSetup never runs on its own).
if require("codeart.setup").needs_setup() then
  table.insert(dashboard_config.config.footer, "Run :CodeArtSetup to pick your languages, theme and plugins")
end

local config = require("codeart.settings").config
if config.dashboard then
  dashboard_config = vim.tbl_deep_extend("force", dashboard_config, config.dashboard)
end

dashboard.setup(dashboard_config)
