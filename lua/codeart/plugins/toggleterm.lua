local toggle_term = require("codeart.utils").safe_require("toggleterm")
if not toggle_term then
  return
end

local toggleterm_config = {
  open_mapping = "<c-t>",
  hide_numbers = true, -- hide the number column in toggleterm buffers
  shade_terminals = false,
  start_in_insert = true,
  -- Always go back to insert mode when entering the terminal window. With
  -- persist_mode the last mode is restored instead, and the window maps
  -- (<A-h/j/k/l>, <Esc>) leave terminal mode first, so it came back in normal.
  persist_mode = false,
  insert_mappings = true, -- whether or not the open mapping applies in insert mode
  persist_size = true,
  direction = "horizontal",
  close_on_exit = true, -- close the terminal window when the process exits
  float_opts = {
    border = "curved",
    width = math.floor(vim.fn.winwidth(0) * 0.80),
    height = math.floor(vim.fn.winheight(0) * 0.90),
    winblend = 3,
  },
}

local exec = vim.fn.executable

if exec("lazygit") == 1 then
  function _G.LAZYGIT_TOGGLE()
    local Terminal = require("toggleterm.terminal").Terminal
    local lazygit = Terminal:new({ cmd = "lazygit", hidden = true, direction = "float" })
    lazygit:toggle()
  end
end

if exec("node") == 1 then
  function _G.NODE_TOGGLE()
    local Terminal = require("toggleterm.terminal").Terminal
    local node = Terminal:new({ cmd = "node", hidden = true, direction = "float" })
    node:toggle()
  end
end

if exec("ncdu") == 1 then
  function _G.NCDU_TOGGLE()
    local Terminal = require("toggleterm.terminal").Terminal
    local ncdu = Terminal:new({ cmd = "ncdu", hidden = true, direction = "float" })
    ncdu:toggle()
  end
end

if exec("htop") == 1 then
  function _G.HTOP_TOGGLE()
    local Terminal = require("toggleterm.terminal").Terminal
    local htop = Terminal:new({ cmd = "htop", hidden = true, direction = "float" })
    htop:toggle()
  end
end

if exec("python3") == 1 or exec("python") == 1 then
  function _G.PYTHON_TOGGLE()
    local Terminal = require("toggleterm.terminal").Terminal
    local python_cmd = exec("python3") == 1 and "python3" or "python"
    local python = Terminal:new({ cmd = python_cmd, hidden = true, direction = "float" })
    python:toggle()
  end
end

if exec("ranger") == 1 then
  function _G.RANGER_TOGGLE()
    local Terminal = require("toggleterm.terminal").Terminal
    local ranger = Terminal:new({ cmd = "ranger", hidden = true, direction = "float" })
    ranger:toggle()
  end
end

local config = require("codeart.settings").config
if config.toggleterm then
  toggleterm_config = vim.tbl_deep_extend("force", toggleterm_config, config.toggleterm)
end

toggle_term.setup(toggleterm_config)
