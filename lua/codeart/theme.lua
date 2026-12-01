local M = {}

-- Add highlight function to make Highlighting easer.
local highlight = require("codeart.utils").highlight

-- Highlighting line number for lsp diagnostics sings based on colorscheme.
vim.api.nvim_create_autocmd({ "ColorScheme", "VimEnter" }, {
  pattern = "*",

  callback = function()
    local fn = vim.fn

    -- Getting diagnostic signs background and foreground colors.
    local error_bcolor = fn.synIDattr(fn.synIDtrans(fn.hlID("DiagnosticSignError")), "fg")
    local info_bcolor = fn.synIDattr(fn.synIDtrans(fn.hlID("DiagnosticSignInfo")), "fg")
    local warn_bcolor = fn.synIDattr(fn.synIDtrans(fn.hlID("DiagnosticSignWarn")), "fg")
    local hint_bcolor = fn.synIDattr(fn.synIDtrans(fn.hlID("DiagnosticSignHint")), "fg")

    local error_fcolor = fn.synIDattr(fn.synIDtrans(fn.hlID("DiagnosticSignError")), "bg")
    local info_fcolor = fn.synIDattr(fn.synIDtrans(fn.hlID("DiagnosticSignInfo")), "bg")
    local warn_fcolor = fn.synIDattr(fn.synIDtrans(fn.hlID("DiagnosticSignWarn")), "bg")
    local hint_fcolor = fn.synIDattr(fn.synIDtrans(fn.hlID("DiagnosticSignHint")), "bg")

    -- Applying thoes colors to diagnostic line number.
    highlight("DiagnosticLineNrError", { bg = error_bcolor, fg = error_fcolor }, { bold = true })
    highlight("DiagnosticLineNrWarn", { bg = warn_bcolor, fg = warn_fcolor }, { bold = true })
    highlight("DiagnosticLineNrInfo", { bg = info_bcolor, fg = info_fcolor }, { bold = true })
    highlight("DiagnosticLineNrHint", { bg = hint_bcolor, fg = hint_fcolor }, { bold = true })

    -- Empty gutter signs; color line numbers via numhl (Neovim 0.10+ diagnostic.config API).
    vim.diagnostic.config({
      signs = {
        text = {
          [vim.diagnostic.severity.ERROR] = "",
          [vim.diagnostic.severity.WARN] = "",
          [vim.diagnostic.severity.INFO] = "",
          [vim.diagnostic.severity.HINT] = "",
        },
        numhl = {
          [vim.diagnostic.severity.ERROR] = "DiagnosticLineNrError",
          [vim.diagnostic.severity.WARN] = "DiagnosticLineNrWarn",
          [vim.diagnostic.severity.INFO] = "DiagnosticLineNrInfo",
          [vim.diagnostic.severity.HINT] = "DiagnosticLineNrHint",
        },
      },
    })
  end,
})

-- Groups whose background is cleared (foreground and styles are kept) by
-- :CodeArtTransparent. Groups that the current colorscheme or a loaded plugin
-- has not defined are skipped, so plugins can still set their own defaults.
-- StatusLine is left alone: lualine draws the statusline with its own groups,
-- and clearing both StatusLine and StatusLineNC would make them identical,
-- which Neovim marks with fill characters (see :h fillchars).
M.transparent_groups = {
  -- Editor chrome.
  "NormalNC",
  "FloatBorder",
  "FloatTitle",
  "FloatFooter",
  "WinSeparator",
  "VertSplit",
  "TabLine",
  "TabLineFill",
  "WinBar",
  "WinBarNC",
  "FoldColumn",
  "CursorLineSign",
  "CursorLineFold",
  "MsgArea",
  -- Sign column: git and diagnostic signs.
  "GitSignsAdd",
  "GitSignsChange",
  "GitSignsDelete",
  "DiagnosticSignError",
  "DiagnosticSignWarn",
  "DiagnosticSignInfo",
  "DiagnosticSignHint",
  -- neo-tree.
  "NeoTreeWinSeparator",
  "NeoTreeFloatNormal",
  "NeoTreeFloatBorder",
  "NeoTreeVertSplit",
  -- Telescope.
  "TelescopeNormal",
  "TelescopeBorder",
  "TelescopePromptNormal",
  "TelescopePromptBorder",
  "TelescopeResultsNormal",
  "TelescopeResultsBorder",
  "TelescopePreviewNormal",
  "TelescopePreviewBorder",
  -- Other plugin windows.
  "WhichKeyNormal",
  "WhichKeyBorder",
  "LazyNormal",
  "MasonNormal",
  "TroubleNormal",
  "TroubleNormalNC",
  "SagaNormal",
  "SagaBorder",
}

local function hl_defined(group)
  local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = group, link = false })
  return ok and type(hl) == "table" and next(hl) ~= nil
end

-- Removing background and/or foreground from some highlight groups.
function M.make_codeart_transparent()
  highlight("Normal", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("NormalNc", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("LineNr", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("CursorLineNr", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("SignColumn", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("EndOfBuffer", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("NormalFloat", { bg = "NONE", ctermbg = "NONE" })
  highlight("Float", { bg = "NONE", ctermbg = "NONE" })

  highlight("AlphaCenter", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("AlphaFooter", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })

  highlight("NeoTreeNormal", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("NeoTreeNormalNC", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("NeoTreeEndOfBuffer", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("NeoTreeDirectoryIcon", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("NeoTreeDirectoryName", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })

  highlight("BufferLineFill", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineDiagnostics", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineTab", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineTabSelected", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineTabClose", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineDuplicate", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineDuplicateSelected", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineDuplicateVisible", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })

  highlight("BufferLineBackground", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineCloseButton", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineCloseButtonSelected", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineCloseButtonVisible", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineBufferVisible", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineSeperator", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineSeperatorVisible", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineGroupSeperator", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineSeparator", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineBufferSelected", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineDiagnostic", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })

  highlight("BufferLinePick", { bg = "NONE", ctermfg = "NONE" })
  highlight("BufferLinePickSelected", { bg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineSeparatorSelected", { bg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineIndicatorSelected", { bg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineDevIconLuaSelected", { bg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineDevIconDefaultInactive", { bg = "NONE", ctermfg = "NONE" })

  highlight("BufferLineError", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineErrorDiagnostic", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineErrorVisible", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineErrorDiagnosticVisible", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineErrorSelected", { bg = "NONE", ctermbg = "NONE" })
  highlight("BufferLineErrorDiagnosticSelected", { bg = "NONE", ctermbg = "NONE" })
  highlight("BufferLineErrorDiagnosticSelected", { bg = "NONE", ctermbg = "NONE" })

  highlight("BufferLineWarning", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineWarningVisible", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineWarningDiagnosticVisible", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineWarningDiagnostic", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineWarningSelected", { bg = "NONE", ctermbg = "NONE" })
  highlight("BufferLineWarningDiagnosticSelected", { bg = "NONE", ctermbg = "NONE" })
  highlight("BufferLineWarningDiagnosticSelected", { bg = "NONE", ctermbg = "NONE" })

  highlight("BufferLineInfo", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineInfoVisible", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineInfoDiagnosticVisible", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineInfoDiagnostic", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineInfoSelected", { bg = "NONE", ctermbg = "NONE" })
  highlight("BufferLineInfoDiagnosticSelected", { bg = "NONE", ctermbg = "NONE" })
  highlight("BufferLineInfoDiagnosticSelected", { bg = "NONE", ctermbg = "NONE" })

  highlight("BufferLineModifiedVisible", { bg = "NONE", fg = "NONE", ctermbg = "NONE", ctermfg = "NONE" })
  highlight("BufferLineModified", { bg = "NONE", ctermbg = "NONE" })
  highlight("BufferLineModifiedSelected", { bg = "NONE", ctermbg = "NONE" })

  highlight("WhichKeyFloat", { bg = "NONE", ctermbg = "NONE" })
  highlight("WhichKey", { bg = "NONE", ctermbg = "NONE" })

  for _, group in ipairs(M.transparent_groups) do
    if hl_defined(group) then
      highlight(group, { bg = "NONE", ctermbg = "NONE" })
    end
  end
end

---Apply config.colorscheme (set by :CodeArtSetup) after other_configs.
---@param name? string
function M.apply_colorscheme(name)
  if type(name) ~= "string" or name == "" then
    return
  end
  local ok, err = pcall(vim.cmd.colorscheme, name)
  if not ok then
    vim.notify(
      "config.colorscheme: could not load " .. name .. ":\n" .. tostring(err),
      vim.log.levels.WARN,
      { title = "CodeArt" }
    )
  end
end

return M
