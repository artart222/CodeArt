-- Default plugin backend: lazy.nvim (uses lazy-lock.json).
local M = {}

local function locked_lazy_commit()
  local ok, lock = pcall(function()
    local lines = vim.fn.readfile(vim.fs.joinpath(vim.fn.stdpath("config"), "lazy-lock.json"))
    return vim.json.decode(table.concat(lines, "\n"))
  end)
  local entry = ok and type(lock) == "table" and lock["lazy.nvim"] or nil
  return type(entry) == "table" and type(entry.commit) == "string" and entry.commit or nil
end

function M.bootstrap()
  local lazy_nvim_path = require("codeart.utils").lazy_nvim_path
  if not vim.uv.fs_stat(lazy_nvim_path) then
    local commit = locked_lazy_commit()
    local cmd = { "git", "clone", "--filter=blob:none", "https://github.com/folke/lazy.nvim.git", lazy_nvim_path }
    if not commit then
      table.insert(cmd, 5, "--branch=stable")
    end
    local out = vim.fn.system(cmd)
    if vim.v.shell_error ~= 0 then
      vim.notify("Failed to clone lazy.nvim:\n" .. out, vim.log.levels.ERROR, { title = "CodeArt" })
      return false
    end
    if commit then
      vim.fn.system({ "git", "-C", lazy_nvim_path, "checkout", "--quiet", commit })
    end
  end
  vim.opt.rtp:prepend(lazy_nvim_path)
  return true
end

function M.config(plugins_path)
  return {
    root = plugins_path,
    defaults = {
      lazy = true,
    },
    git = {
      timeout = 300,
    },
    ui = {
      border = "single",
    },
    performance = {
      cache = {
        enabled = true,
      },
      rtp = {
        disabled_plugins = {
          "2html_plugin",
          "gzip",
          "matchit",
          "rrhelper",
          "netrw",
          "netrwPlugin",
          "netrwSettings",
          "netrwFileHandlers",
          "dir",
          "zip",
          "zipPlugin",
          "tar",
          "tarPlugin",
          "getscript",
          "getscriptPlugin",
          "vimball",
          "vimballPlugin",
          "logipat",
          "spellfile_plugin",
        },
      },
    },
  }
end

function M.setup(plugins, opts)
  opts = opts or {}
  if not M.bootstrap() then
    return false
  end
  local plugins_path = opts.plugins_path or require("codeart.utils").plugins_path
  require("lazy").setup(plugins, M.config(plugins_path))
  return true
end

return M
