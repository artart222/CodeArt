-- One place for every fuzzy-picker action CodeArt wires to a key, a
-- which-key entry or a dashboard button. `config.picker` chooses the backend:
--   "telescope" (default): the same `:Telescope ...` commands as before
--   "snacks": the picker module of snacks.nvim (Telescope is not loaded)

local M = {}

M.backends = { "telescope", "snacks" }
M.default = "telescope"

-- action = { telescope = ":Telescope" arguments, snacks = function }
-- Snacks functions are called with `Snacks` loaded.
M.actions = {
  find_files = {
    telescope = "find_files",
    snacks = function(S)
      S.picker.files()
    end,
  },
  find_directories = {
    telescope = "find_directories",
    snacks = function(S)
      M.snacks_directories(S)
    end,
  },
  oldfiles = {
    telescope = "oldfiles",
    snacks = function(S)
      S.picker.recent()
    end,
  },
  live_grep = {
    telescope = "live_grep",
    snacks = function(S)
      S.picker.grep()
    end,
  },
  marks = {
    telescope = "marks",
    snacks = function(S)
      S.picker.marks()
    end,
  },
  buffers = {
    telescope = "buffers",
    snacks = function(S)
      S.picker.buffers()
    end,
  },
  help_tags = {
    telescope = "help_tags",
    snacks = function(S)
      S.picker.help()
    end,
  },
  git_bcommits = {
    telescope = "git_bcommits",
    snacks = function(S)
      S.picker.git_log_file()
    end,
  },
  git_branches = {
    telescope = "git_branches",
    snacks = function(S)
      S.picker.git_branches()
    end,
  },
  git_commits = {
    telescope = "git_commits",
    snacks = function(S)
      S.picker.git_log()
    end,
  },
  git_status = {
    telescope = "git_status",
    snacks = function(S)
      S.picker.git_status()
    end,
  },
  colorscheme = {
    telescope = "colorscheme",
    snacks = function(S)
      -- Without the live preview, like `:Telescope colorscheme`.
      S.picker.colorschemes({ preview = "none", layout = { preset = "select" } })
    end,
  },
  colorscheme_preview = {
    telescope = "colorscheme enable_preview=true",
    snacks = function(S)
      S.picker.colorschemes()
    end,
  },
  diagnostics = {
    telescope = "diagnostics",
    snacks = function(S)
      S.picker.diagnostics()
    end,
  },
}

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.WARN, { title = "CodeArt" })
end

---Validate config.picker in the merged settings (in place). Unknown values,
---and "snacks" while snacks.nvim is disabled, fall back to "telescope".
---@param values table merged settings
---@return string backend
function M.validate(values)
  local config = values.config
  local value = config.picker
  if value == nil then
    value = M.default
  end
  local fallback
  if not vim.tbl_contains(M.backends, value) then
    fallback = string.format(
      '`config.picker = %s` is not a picker CodeArt supports (use "telescope" or "snacks"). Using "telescope".',
      vim.inspect(value)
    )
  elseif value == "snacks" and values.disable_plugins.snacks then
    fallback = '`config.picker = "snacks"` needs snacks.nvim, but `disable_plugins.snacks = true`. Using "telescope".'
  end
  if fallback then
    M.invalid = fallback
    value = M.default
    vim.schedule(function()
      notify(fallback)
    end)
  else
    M.invalid = nil
  end
  config.picker = value
  return value
end

---The active backend: "telescope" or "snacks".
function M.backend()
  local ok, settings = pcall(require, "codeart.settings")
  local value = ok and settings.config and settings.config.picker
  return vim.tbl_contains(M.backends, value) and value or M.default
end

---True when the active backend's plugin is enabled and installed.
function M.available()
  local utils = require("codeart.utils")
  local disable = require("codeart.settings").disable_plugins
  if M.backend() == "snacks" then
    return not disable.snacks and utils.is_plugin_installed("snacks.nvim")
  end
  -- Same check CodeArt used before config.picker existed.
  return utils.is_plugin_installed("telescope.nvim")
end

---Plugin name of the active backend, for descriptions and health.
function M.plugin_name()
  return M.backend() == "snacks" and "snacks.nvim" or "telescope.nvim"
end

---Open a picker action.
---@param action string key of M.actions
function M.open(action)
  local spec = M.actions[action]
  if not spec then
    notify("Unknown picker action: " .. tostring(action), vim.log.levels.ERROR)
    return
  end
  if M.backend() == "snacks" then
    local ok, snacks = pcall(require, "snacks")
    if not ok then
      notify("snacks.nvim is not available: " .. tostring(snacks), vim.log.levels.ERROR)
      return
    end
    return spec.snacks(snacks)
  end
  vim.cmd("Telescope " .. spec.telescope)
end

---Right-hand side for a key map or which-key entry. With Telescope this is
---the same `:Telescope ...<CR>` string as before; with snacks a function.
---@param action string
---@return string|function
function M.rhs(action)
  if M.backend() == "snacks" then
    return function()
      M.open(action)
    end
  end
  return ":Telescope " .. M.actions[action].telescope .. "<CR>"
end

---Action for a dashboard-nvim button (a command string or a function).
---@param action string
---@return string|function
function M.dashboard_action(action)
  if M.backend() == "snacks" then
    return function()
      M.open(action)
    end
  end
  return "Telescope " .. M.actions[action].telescope
end

---Route vim.ui.select (code actions, the settings migration question, ...)
---through the chosen picker, loading it on first use:
--- - "snacks": the snacks picker's select (unless
---   config.snacks.picker.ui_select = false)
--- - "telescope": telescope-ui-select, only if you added that plugin;
---   otherwise Neovim's built-in menu stays
function M.setup_ui_select()
  local builtin = vim.ui.select
  local backend = M.backend()
  if not M.available() then
    return
  end
  local wrapper
  if backend == "snacks" then
    wrapper = function(...)
      local ok, snacks = pcall(require, "snacks")
      if ok and vim.ui.select == wrapper then
        local opts = snacks.config.picker or {}
        vim.ui.select = opts.ui_select == false and builtin or snacks.picker.select
      elseif vim.ui.select == wrapper then
        vim.ui.select = builtin
      end
      return vim.ui.select(...)
    end
  else
    local lazy_ok, lazy_config = pcall(require, "lazy.core.config")
    if not (lazy_ok and lazy_config.plugins["telescope-ui-select.nvim"]) then
      return
    end
    wrapper = function(...)
      local ok, telescope = pcall(require, "telescope")
      if ok then
        -- Replaces vim.ui.select when the extension loads.
        pcall(telescope.load_extension, "ui-select")
      end
      if vim.ui.select == wrapper then
        vim.ui.select = builtin
      end
      return vim.ui.select(...)
    end
  end
  vim.ui.select = wrapper
end

---Find a directory, cd into it and reveal it in the file explorer, like the
---telescope_find_directories extension.
function M.snacks_directories(S)
  local fd = vim.fn.executable("fd") == 1 and "fd" or (vim.fn.executable("fdfind") == 1 and "fdfind" or nil)
  if not fd then
    notify("Find directories needs `fd` (or `fdfind`) on PATH.")
    return
  end
  S.picker.pick({
    source = "find_directories",
    title = "Find Directories",
    finder = "proc",
    cmd = fd,
    args = { "--type=d", "--follow", "--exclude=.git", "--color=never" },
    transform = function(item)
      item.file = item.text
      item.dir = true
    end,
    format = "file",
    preview = "directory",
    confirm = function(picker, item)
      picker:close()
      if not item then
        return
      end
      vim.cmd.cd(vim.fn.fnameescape(item.text))
      vim.cmd("enew")
      if vim.fn.exists(":Neotree") == 2 then
        vim.cmd("Neotree reveal")
      end
    end,
  })
end

return M
