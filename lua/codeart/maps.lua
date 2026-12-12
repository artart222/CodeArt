-- Function for make mapping easier.
local map = require("codeart.utils").map
-- Some functions to check if plugin is installed and disabled.
local disabled_plugins = require("codeart.settings").disable_plugins
local is_plugin_installed = require("codeart.utils").is_plugin_installed

-- Map leader key to space.
vim.g.mapleader = " "

-- Comments: Neovim's built-in gc/gcc plus gco/gcO/gcA, gb/gbc and <leader>/.
if not disabled_plugins.comment then
  require("codeart.comment").setup()
end

-- Split navigations.
map("n", "<A-j>", "<C-w><C-j>")
map("n", "<A-k>", "<C-w><C-k>")
map("n", "<A-l>", "<C-w><C-l>")
map("n", "<A-h>", "<C-w><C-h>")

-- Edge-aware split resizing (replaces vim-resize). Defaults to <C-arrows>
-- in normal and terminal mode; set config.resize.keys = "shift_hjkl" to
-- restore Shift+h/j/k/l. H, J, K and L are stock Vim motions by default.
if not disabled_plugins.resize then
  require("codeart.resize").setup(require("codeart.settings").config.resize)
else
  require("codeart.resize").define_shims()
end

-- Buffer switching.
if is_plugin_installed("bufferline.nvim") and not disabled_plugins.nvim_bufferline then
  map("n", "<S-Tab>", ":BufferLineCyclePrev<CR>")
  map("n", "<Tab>", ":BufferLineCycleNext<CR>")
end

-- Moving lines in visual select mode.
map("v", "K", ":move '<-2<CR>gv-gv")
map("v", "J", ":move '>+1<CR>gv-gv")

-- Terminal mapping for resizing and moving between splits.
map("t", "<esc>", "<C-\\><C-n>")
map("t", "<A-h>", "<c-\\><c-n><c-w>h")
map("t", "<A-j>", "<c-\\><c-n><c-w>j")
map("t", "<A-k>", "<c-\\><c-n><c-w>k")
map("t", "<A-l>", "<c-\\><c-n><c-w>l")

-- ToggleTerm.
if is_plugin_installed("toggleterm.nvim") and not disabled_plugins.toggleterm then
  map("n", "<C-t>", ":ToggleTerm<CR>")
end

-- Don't copy the replaced text after pasting.
map("v", "p", '"_dP')

-- With this you can use Tab and Shift+Tab multiple time for changing indent when you visual selected text.
-- For visual mode.
map("v", "<TAB>", ">gv", { noremap = true, silent = true })
map("v", "<S-TAB>", "<gv", { noremap = true, silent = true })
-- For visual-block mode.
map("x", "<TAB>", ">gv", { noremap = true, silent = true })
map("x", "<S-TAB>", "<gv", { noremap = true, silent = true })

-- Multicursor keys (config.multicursor.enabled, Neovim 0.13 or later).
require("codeart.multicursor").setup()

-- Android extra (config.extras.android): <leader>A and :CodeArtAndroid.
if require("codeart.extras").on("android") then
  require("codeart.android").setup()
end
