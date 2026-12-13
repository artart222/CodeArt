local lualine_setup = require("codeart.utils").safe_require("lualine")
if not lualine_setup then
  return
end

local utils = require("codeart.plugins.lualine.components")

-- Some preconfigured styles.
local lualine_styles = {
  {
    { left = " ", right = " " },
    { left = "│", right = "│" },
  },
  {
    { left = " ", right = "" },
    { left = " ", right = " " },
  },
  {
    { left = "", right = "" },
    { left = " ", right = " " },
  },
  {
    { left = "", right = "" },
    { left = "", right = "" },
  },
  {
    { left = "", right = "" },
    { left = " ", right = " " },
  },
}

local lualine_style
local section_char, component_char
local config = require("codeart.settings").config
-- If user has configured lualine style
if config.user_lualine_style then
  -- If user lualine style is number
  if type(config.user_lualine_style) == "number" then
    lualine_style = config.user_lualine_style
    section_char = lualine_styles[lualine_style][1]
    component_char = lualine_styles[lualine_style][2]
    -- If user lualine is custome character use that
  elseif type(config.user_lualine_style) == "table" then
    section_char = config.user_lualine_style[1]
    component_char = config.user_lualine_style[2]
  end
else
  -- If user doesn't configured style use default config.
  lualine_style = 1
  section_char = lualine_styles[1][1]
  component_char = lualine_styles[1][2]
end

local lualine_config = {
  options = {
    globalstatus = true,
    theme = "auto",
    disabled_filetypes = {
      "TelescopePrompt",
      "TelescopeResults",
      "aerial",
      "dapui_scopes",
      "dapui_breakpoints",
      "dapui_stacks",
      "dapui_watches",
      "dap-repl",
    },

    section_separators = section_char,
    component_separators = component_char,
  },
  extensions = { "fugitive", "neo-tree", "toggleterm", "aerial", "quickfix", "symbols-outline" },
  sections = {
    lualine_a = { "mode" },
    lualine_b = {
      { "branch" },
      {
        "diff",
        symbols = { added = "  ", modified = "  ", removed = " " }, -- changes diff symbols
      },
      { "diagnostics" },
    },
    lualine_c = {
      { "filetype", icon_only = true, padding = { left = 1, right = 0 }, separator = " " },
      { "filename", padding = { left = 0, right = 1 } },
    },
    lualine_x = {
      -- The number of multicursors (config.multicursor, empty when off).
      { utils.multicursor },
      {
        utils.lsp_name,
        color = { gui = "none" },
      },
      {
        utils.treesitter_status,
        color = {
          -- Setting DiffChange color if termguicolors is setted.
          fg = (vim.opt.termguicolors:get() and vim.fn.synIDattr(vim.fn.synIDtrans(vim.fn.hlID("DiffChange")), "fg")),
        },
      },
      "fileformat",
    },
    lualine_y = { "progress" },
    lualine_z = { "location" },
  },
}

if config.lualine then
  lualine_config = vim.tbl_deep_extend("force", lualine_config, config.lualine)
end

lualine_setup.setup(lualine_config)
