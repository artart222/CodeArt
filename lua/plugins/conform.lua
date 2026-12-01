local utils = require("utils")
local conform = utils.safe_require("conform")
if not conform then
  return
end

-- Formatters come from the active language packs (lua/codeart/languages/);
-- user_settings.config.conform is merged over them (a filetype's list there
-- replaces the pack's list).
local packs = require("codeart.languages").get_tools()
local conform_config = {
  formatters_by_ft = vim.deepcopy(packs.formatters_by_ft),
  formatters = vim.deepcopy(packs.formatters),
}

local config = require("user_settings").config
local user_fts = {}
if config.conform then
  conform_config = vim.tbl_deep_extend("force", conform_config, config.conform)
  user_fts = config.conform.formatters_by_ft or {}
end

conform.setup(conform_config)

-- Map conform formatter ids to PATH binaries; warn once per formatter when a filetype needs it.
local formatter_bins = {
  clang_format = "clang-format",
}

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("CodeArtConformDeps", { clear = true }),
  callback = function(args)
    local formatters = conform_config.formatters_by_ft[args.match]
    -- Pack formatters are installed by Mason (:CodeArtLanguages shows them).
    if not formatters or not user_fts[args.match] then
      return
    end
    for _, formatter in ipairs(formatters) do
      local bin = formatter_bins[formatter] or formatter
      utils.warn_missing_executable(
        bin,
        string.format(
          "conform.nvim: `%s` was not found on PATH (formatter for %s).\n"
            .. "Install it via Mason or your package manager, or format will fall back to LSP when possible.",
          bin,
          args.match
        )
      )
    end
  end,
})
