-- Defining alias for vim.opt.
local opt = vim.opt

-- Defining alias for some functions.
local is_plugin_installed = require("codeart.utils").is_plugin_installed
local disable_plugins = require("codeart.settings").disable_plugins
local autocmd = vim.api.nvim_create_autocmd

-- Decrease time of completion menu.
opt.updatetime = 300

-- Set cursorhold updatetime(:  .
vim.g.cursorhold_updatetime = 100

-- Set file encoding to utf-8.
opt.fileencoding = "utf-8"

-- Line number settings.
opt.number = true
opt.numberwidth = 2
opt.relativenumber = true

-- Hide ~ from end of lines.
vim.opt.fillchars = { eob = " " }

-- Set signcolumn width to 3.
vim.opt.signcolumn = "yes:3"

-- Remove showing mode.
opt.showmode = false

-- Adding true color to NeoVim.
opt.termguicolors = true

-- Enable clipboard.
opt.clipboard = "unnamedplus"

-- Warn when no system clipboard provider is available (Linux).
if require("codeart.utils").os == "Linux" then
  require("codeart.utils").warn_missing_executable(
    { "xclip", "xsel", "wl-copy" },
    "Clipboard: no provider found (`xclip`, `xsel`, or `wl-copy`).\n"
      .. "Install one for your display server so unnamedplus yank/paste works "
      .. "(X11: xclip/xsel, Wayland: wl-clipboard).",
    "clipboard"
  )
end

-- Enable mouse in all modes.
opt.mouse = "a"

-- Setting colorcolumn. This is set because of
-- this (https://github.com/lukas-reineke/indent-blankline.nvim/issues/59)
-- indent-blankline bug.
opt.colorcolumn = "9999"

-- With set hidden you’re telling Neovim that you can
-- have unsaved worked that’s not displayed on your screen.
opt.hidden = true

-- Set indentation stuf.
opt.tabstop = 8
opt.shiftwidth = 4
opt.smartindent = true
opt.smartcase = true
opt.expandtab = true

-- Setting completion menu height.
opt.pumheight = 20 -- pop up menu height.

-- Set searching stuf.
opt.hlsearch = true
opt.incsearch = true
opt.ignorecase = true

-- Set terminal bidirectual.
-- For writing in right to left languages like arabic, persian and hebrew.
opt.termbidi = true

-- Without this option some times backspace did not work correctly.
opt.backspace = "indent,eol,start"

-- For opening splits on right or bottom.
opt.splitbelow = true
opt.splitright = true

-- Setting time that Neovim wait after each keystroke.
opt.timeoutlen = 200

-- Setting up autocomplete menu.
opt.completeopt = { "menuone", "noselect" }

-- Fold settings: syntax-highlighted closed folds, Tree-sitter fallback
-- (LspAttach switches to vim.lsp.foldexpr() when a server supports it).
opt.foldmethod = "expr"
opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
opt.foldtext = ""
opt.foldlevel = 99

-- Enables the experimental Lua module loader.
vim.loader.enable()

-- Set line number for help files.
autocmd("FileType", {
  pattern = "help",
  callback = function()
    opt.number = true
    opt.relativenumber = false
  end,
})

-- Create missing parent directories when saving a file (replaces mkdir.nvim).
-- Skips remote and plugin buffers such as scp://, oil:// or fugitive://.
if not disable_plugins.mkdir then
  autocmd({ "BufWritePre", "FileWritePre" }, {
    group = vim.api.nvim_create_augroup("CodeArtMkdir", { clear = true }),
    callback = function(args)
      if args.match:match("^%a[%w+.-]*://") then
        return
      end
      local dir = vim.fs.dirname(vim.fn.fnamemodify(args.match, ":p"))
      if dir and vim.fn.isdirectory(dir) == 0 then
        vim.fn.mkdir(dir, "p")
      end
    end,
  })
end

-- Attach nvim-colorizer to every buffer that is read. The require() also
-- lazy-loads the plugin (and runs its setup) on the first BufRead.
if not disable_plugins.nvim_colorizer then
  autocmd("BufRead", {
    group = vim.api.nvim_create_augroup("CodeArtColorizer", { clear = true }),
    pattern = "*",
    callback = function(args)
      if not is_plugin_installed("nvim-colorizer.lua") then
        return
      end
      local ok, colorizer = pcall(require, "colorizer")
      if ok then
        colorizer.attach_to_buffer(args.buf)
      end
    end,
  })
end

-- Active-parameter virtual-text hint (replaces lsp_signature.nvim's hint).
if not disable_plugins.signature_hint then
  require("codeart.signature_hint").setup(require("codeart.settings").config.signature_hint)
end

-- Set or unset line number, relativenumber and cursorline in different buffers.
-- If buffer is terminal start in insertmode.
-- FIX: This doesn't work in ToggleTerm and it works in normal terminals if
-- only you open terminal go to other buffer and again come back to terminal.
-- autocmd("BufEnter", {
--   callback = function()
--     if vim.o.buftype == "terminal" then
--       opt.number = false
--       opt.relativenumber = false
--       opt.cursorline = false
--       vim.cmd("startinsert")
--     else
--       opt.number = true
--       opt.relativenumber = true
--       opt.cursorline = true
--     end
--   end,
-- })

-- Auto open nvim-tree when writing (nvim .) in command line
-- and auto open Alpha when nothing given as argument.
if vim.fn.index(vim.fn.argv(), ".") >= 0 then
  autocmd("VimEnter", {
    pattern = "*",
    callback = function()
      if is_plugin_installed("neo-tree.nvim") and not disable_plugins.neo_tree then
        vim.cmd("Neotree reveal")
      end
    end,
  })
  vim.api.nvim_buf_delete(0, {})
elseif vim.fn.len(vim.fn.argv()) == 0 then
  autocmd("VimEnter", {
    pattern = "*",
    callback = function()
      if is_plugin_installed("dashboard-nvim") and not disable_plugins.dashboard then
        vim.cmd("Dashboard")
      end
    end,
  })
end

-- Defining CodeArtUpdate commands.
vim.api.nvim_create_user_command("CodeArtUpdate", function(args)
  require("codeart.utils").update(args.args)
end, {
  nargs = "?",
  complete = function()
    return { "check", "stash", "rollback" }
  end,
  desc = "Update CodeArt, plugins, Mason tools and parsers (check: only report; stash: keep local changes; rollback: back to an earlier version)",
})

-- :CodeArtSetup asks a few questions and writes user/settings.lua. It
-- only runs when you call it.
vim.api.nvim_create_user_command("CodeArtSetup", function()
  require("codeart.setup").run()
end, { nargs = 0, desc = "Pick languages, theme, picker and plugins; writes user/settings.lua" })

-- :CodeArtProjects (<leader>fp) picks a recent project (lua/codeart/projects.lua).
vim.api.nvim_create_user_command("CodeArtProjects", function()
  require("codeart.projects").pick()
end, { nargs = 0, desc = "Pick a recent project: cd into it and load its session or find a file" })

-- NOTE: Set your shell to powershell because of :CodeArtUpdate command and
-- other problems with cmd in Windows.
if require("codeart.utils").os == "Windows_NT" then
  vim.opt.shell = vim.fn.executable("pwsh") == 1 and "pwsh" or "powershell"
  vim.opt.shellcmdflag =
    "-NoLogo -NoProfile -ExecutionPolicy RemoteSigned -Command [Console]::InputEncoding=[Console]::OutputEncoding=[System.Text.Encoding]::UTF8;"
  vim.opt.shellredir = "-RedirectStandardOutput %s -NoNewWindow -Wait"
  vim.opt.shellpipe = "2>&1 | Out-File -Encoding UTF8 %s; exit $LastExitCode"
  vim.opt.shellquote = ""
  vim.opt.shellxquote = ""
end

-- Creating CodeArtTransparent command.
vim.api.nvim_create_user_command("CodeArtTransparent", function()
  require("codeart.theme").make_codeart_transparent()
end, { nargs = 0 })

-- Hide the global statusline and the cursorline in plugin windows. The
-- filetype lists live in config.statusline_hide / config.cursorline_hide
-- (lua/codeart/defaults.lua) and can be replaced from user/settings.lua.
local ui_config = require("codeart.settings").config
-- Reload files changed outside Neovim. On Neovim 0.13+, 'autoread' is driven
-- by OS file watchers (uv_fs_event_t); on 0.12, fall back to checktime on
-- focus/buffer/terminal events. Keep a light FocusGained check on 0.13 for
-- atomic replaces and network filesystems where fs events may not fire.
if ui_config.autoread ~= false then
  opt.autoread = true
  local events = vim.fn.has("nvim-0.13") == 1 and { "FocusGained" }
    or { "FocusGained", "BufEnter", "TermClose", "TermLeave" }
  autocmd(events, {
    group = vim.api.nvim_create_augroup("CodeArtAutoread", { clear = true }),
    callback = function()
      if vim.fn.mode() ~= "c" then
        pcall(vim.cmd, "silent! checktime")
      end
    end,
  })
else
  opt.autoread = false
end

local statusline_hide = ui_config.statusline_hide or {}
local cursorline_hide = ui_config.cursorline_hide or {}

autocmd({ "FileType", "BufEnter" }, {
  group = vim.api.nvim_create_augroup("CodeArtHideUi", { clear = true }),
  callback = function()
    local ft = vim.bo.filetype
    local hide_statusline = vim.tbl_contains(statusline_hide, ft)
    opt.laststatus = hide_statusline and 0 or 3
    opt.ruler = not hide_statusline
    opt.cursorline = not vim.tbl_contains(cursorline_hide, ft)
  end,
})
