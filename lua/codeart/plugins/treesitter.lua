local nvim_treesitter = require("codeart.utils").safe_require("nvim-treesitter")
if not nvim_treesitter then
  return
end

require("codeart.utils").warn_missing_executable(
  "tree-sitter",
  "tree-sitter CLI not found on PATH. Install tree-sitter-cli ≥ 0.26.1 via your OS package manager (e.g. brew install tree-sitter-cli), then restart Neovim and run :TSUpdate."
)

nvim_treesitter.setup({})

-- Opt-in only (no default parsers). Configure via config.treesitter.ensure_installed.
local ensure_installed = {}
local user_config = require("codeart.settings").config
if user_config.treesitter and user_config.treesitter.ensure_installed then
  ensure_installed = user_config.treesitter.ensure_installed
end

if #ensure_installed > 0 then
  local installed = nvim_treesitter.get_installed()
  local missing = vim.tbl_filter(function(lang)
    return not vim.tbl_contains(installed, lang)
  end, ensure_installed)

  if #missing > 0 then
    nvim_treesitter.install(missing)
  end
end

local ts_indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"

local function attach_buffer(buf)
  if not buf or not vim.api.nvim_buf_is_valid(buf) then
    return false
  end
  local ft = vim.bo[buf].filetype
  if vim.bo[buf].buftype ~= "" or ft == "" or ft == "bigfile" or vim.b[buf].codeart_bigfile then
    if vim.bo[buf].indentexpr == ts_indentexpr then
      vim.bo[buf].indentexpr = ""
    end
    return false
  end
  local ok = pcall(vim.treesitter.start, buf)
  if not ok or not vim.api.nvim_buf_is_valid(buf) then
    if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].indentexpr == ts_indentexpr then
      vim.bo[buf].indentexpr = ""
    end
    return false
  end
  if ft ~= "python" then
    vim.bo[buf].indentexpr = ts_indentexpr
  end
  return true
end

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("CodeArtTreesitter", { clear = true }),
  callback = function(args)
    attach_buffer(args.buf)
  end,
})
