-- nvim-dap-view, the debug UI when config.debug.ui = "dap-view". Options in
-- config.dapview are merged into require("dap-view").setup().
local dapview = require("codeart.utils").safe_require("dap-view")
if not dapview then
  return
end

local dapview_config = {
  -- The sections in the winbar; the program's output is the console, which
  -- shares the window of the program's terminal.
  winbar = {
    show = true,
    sections = { "watches", "scopes", "exceptions", "breakpoints", "threads", "repl", "console" },
    default_section = "scopes",
    controls = { enabled = true },
  },
  -- At the bottom like the console and REPL of nvim-dap-ui. Since 2.11 the UI
  -- opens on its own when a session starts (config.debug.auto_open_ui).
  windows = {
    size = 0.3,
    position = "below",
  },
}

local config = require("codeart.settings").config
if config.dapview then
  dapview_config = vim.tbl_deep_extend("force", dapview_config, config.dapview)
end

dapview.setup(dapview_config)
