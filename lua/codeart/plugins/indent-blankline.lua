local blankline = require("codeart.utils").safe_require("ibl")
if not blankline then
  return
end

local indent_blankline_styles = {
  "▏",
  "¦",
  "┆",
  "│",
  "⎸",
  "|",
}
local config = require("codeart.settings").config
if config.user_indent_blankline_style then
  if type(config.user_indent_blankline_style) == "number" then
    local indent_blankline_style = config.user_indent_blankline_style
    vim.g.indent_blankline_char = indent_blankline_styles[indent_blankline_style]
    vim.g.indent_blankline_context_char = indent_blankline_styles[indent_blankline_style]
  elseif type(config.user_indent_blankline_style) == "string" then
    local indent_blankline_style = config.user_indent_blankline_style
    vim.g.indent_blankline_char = indent_blankline_style
    vim.g.indent_blankline_context_char = indent_blankline_style
  end
else
  vim.g.indent_blankline_char = indent_blankline_styles[1]
  vim.g.indent_blankline_context_char = indent_blankline_styles[1]
end

local blankline_config = {
  indent = { char = vim.g.indent_blankline_char },
  whitespace = { remove_blankline_trail = true },
  scope = { show_start = false, show_end = false, char = vim.g.indent_blankline_char },
  exclude = {
    buftypes = { "terminal", "nofile", "help" },
    filetypes = {
      "help",
      "toggleterm",
      "alpha",
      "dashboard",
      "lazy",
      "mason",
      "lspinfo",
      "neo-tree",
      "vista_kind",
      "terminal",
      "TelescopePrompt",
      "TelescopeResults",
      "bigfile", -- config.bigfile
    },
  },
}

if config.indent_blankline then
  blankline_config = vim.tbl_deep_extend("force", blankline_config, config.indent_blankline)
end

-- A user's exclude.filetypes replaces the list above; big files (config.bigfile)
-- stay excluded either way.
local excluded = vim.tbl_get(blankline_config, "exclude", "filetypes")
if type(excluded) == "table" and not vim.tbl_contains(excluded, "bigfile") then
  excluded = vim.list_extend(vim.deepcopy(excluded), { "bigfile" })
  blankline_config.exclude.filetypes = excluded
end

-- Disable indent-blankline on these pages.
blankline.setup(blankline_config)
