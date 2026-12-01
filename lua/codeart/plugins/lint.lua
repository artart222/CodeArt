local lint = require("codeart.utils").safe_require("lint")
if not lint then
  return
end

-- Linters from the active language packs first, then config.lint.
local packs = require("codeart.languages").get_tools()
if next(packs.linters_by_ft) then
  lint.linters_by_ft = vim.tbl_deep_extend("force", lint.linters_by_ft or {}, packs.linters_by_ft)
end

local config = require("codeart.settings").config
if config.lint then
  if config.lint.linters_by_ft and next(config.lint.linters_by_ft) then
    lint.linters_by_ft = vim.tbl_deep_extend("force", lint.linters_by_ft or {}, config.lint.linters_by_ft)
  end
  if config.lint.linters then
    for name, def in pairs(config.lint.linters) do
      lint.linters[name] = def
    end
  end
end

local lint_augroup = vim.api.nvim_create_augroup("CodeArtLint", { clear = true })

local user_linters = (config.lint and config.lint.linters_by_ft) or {}

vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
  group = lint_augroup,
  callback = function(args)
    local ft = vim.bo[args.buf].filetype
    if packs.linters_by_ft[ft] and not user_linters[ft] then
      -- Pack linters run once Mason has installed them; no errors before that.
      lint.try_lint(require("codeart.plugins.lsp.utils").list_available_linters(args.buf))
    else
      lint.try_lint()
    end
  end,
})
