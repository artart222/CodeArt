local dapui = require("codeart.utils").safe_require("dapui")
if not dapui then
  return
end

local dapui_config = {
  controls = {
    element = "repl",
    enabled = true,
    icons = {
      disconnect = "",
      pause = "",
      play = "",
      run_last = "",
      step_back = "",
      step_into = "",
      step_out = "",
      step_over = "",
      terminate = "",
    },
  },
  element_mappings = {},
  expand_lines = true,
  floating = {
    border = "single",
    mappings = {
      close = { "q", "<Esc>" },
    },
  },
  force_buffers = true,
  icons = {
    collapsed = "",
    current_frame = "",
    expanded = "",
  },
  -- Variables get most of the side panel; the program's output (console)
  -- and the REPL share the bottom. Since 2.11 the UI opens on its own when a
  -- session starts (config.debug.auto_open_ui).
  layouts = {
    {
      elements = {
        { id = "scopes", size = 0.45 },
        { id = "watches", size = 0.2 },
        { id = "stacks", size = 0.2 },
        { id = "breakpoints", size = 0.15 },
      },
      position = "left",
      size = 45,
    },
    {
      elements = {
        { id = "console", size = 0.55 },
        { id = "repl", size = 0.45 },
      },
      position = "bottom",
      size = 12,
    },
  },
  mappings = {
    edit = "e",
    expand = { "<CR>", "<2-LeftMouse>" },
    open = "o",
    remove = "d",
    repl = "r",
    toggle = "t",
  },
  render = {
    indent = 1,
    max_value_lines = 100,
  },
}

local config = require("codeart.settings").config
if config.dapui then
  dapui_config = vim.tbl_deep_extend("force", dapui_config, config.dapui)
end

dapui.setup(dapui_config)
