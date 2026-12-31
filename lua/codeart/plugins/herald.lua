local herald = require("codeart.utils").safe_require("herald")
if not herald then
  return
end

local settings = require("codeart.settings")
local user = type(settings.config.herald) == "table" and settings.config.herald or {}
local skip_winbar = user.skip_winbar ~= false

-- CodeArt's global status line already shows the active file, Git branch and
-- diagnostics. Keep each window's label to the file name by default.
local opts = {
  position = "top_right",
  margin = 2, -- leave room for nvim-scrollview on the right edge
  filename_mode = "name",
  show_icons = not settings.disable_plugins.nvim_web_devicons,
  show_modified = false,
  show_readonly = false,
  show_git_branch = false,
  show_diagnostics = false,
  modified_hl = false,
  excluded_filetypes = {
    "NvimTree",
    "neo-tree",
    "neo-tree-popup",
    "packer",
    "qf",
    "help",
    "man",
    "lspinfo",
    "spectre_panel",
    "tsplayground",
    "DressingSelect",
    "TelescopePrompt",
    "TelescopeResults",
    "dashboard",
    "alpha",
    "lazy",
    "mason",
    "Outline",
    "trouble",
    "scrollview",
    "xmap",
  },
  custom_formatter = function(chunks, buf)
    if vim.api.nvim_buf_get_name(buf) == "" then
      return {}
    end
    if skip_winbar then
      local wins = vim.fn.win_findbuf(buf)
      local all_have_winbar = #wins > 0
      for _, win in ipairs(wins) do
        if vim.wo[win].winbar == "" then
          all_have_winbar = false
          break
        end
      end
      if all_have_winbar then
        return {}
      end
    end
    return chunks
  end,
}

for _, key in ipairs(require("codeart.schema_v3").EXTRA_OPTION_KEYS.herald) do
  if key ~= "skip_winbar" and user[key] ~= nil then
    opts[key] = user[key]
  end
end
if settings.disable_plugins.nvim_web_devicons then
  opts.show_icons = false
end

herald.setup(opts)

if skip_winbar then
  vim.api.nvim_create_autocmd("OptionSet", {
    group = vim.api.nvim_create_augroup("CodeArtHerald", { clear = true }),
    pattern = "winbar",
    callback = function()
      herald.refresh()
    end,
  })
end

return herald
