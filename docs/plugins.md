# Plugins

CodeArt's plugins are declared in `lua/codeart/plugins.lua`, managed by [lazy.nvim](https://github.com/folke/lazy.nvim), and lazy-loaded where possible. Their versions are pinned in `lazy-lock.json`. Each one can be turned off with the flag in the last column (set it to `true` under `M.disable_plugins`; see [Configuration](configuration.md#mdisable_plugins)).

## UI

| Plugin | Purpose | Flag |
|--------|---------|------|
| [dashboard-nvim](https://github.com/nvimdev/dashboard-nvim) | Start screen | `dashboard` |
| [neo-tree.nvim](https://github.com/nvim-neo-tree/neo-tree.nvim) | File tree | `neo_tree` |
| [bufferline.nvim](https://github.com/akinsho/bufferline.nvim) | Buffer tabs | `nvim_bufferline` |
| [lualine.nvim](https://github.com/nvim-lualine/lualine.nvim) | Status line | `lualine` |
| [which-key.nvim](https://github.com/folke/which-key.nvim) | Key map hints | `which_key` |
| [indent-blankline.nvim](https://github.com/lukas-reineke/indent-blankline.nvim) | Indent guides | `indent_blankline` |
| [nvim-scrollview](https://github.com/dstein64/nvim-scrollview) | Scrollbar | `scrollview` |
| [nvim-web-devicons](https://github.com/nvim-tree/nvim-web-devicons) | File icons | `nvim_web_devicons` |
| [nvim-colorizer.lua](https://github.com/NvChad/nvim-colorizer.lua) | Color code previews | `nvim_colorizer` |
| [snacks.nvim](https://github.com/folke/snacks.nvim) | Zen mode, buffer zoom, optional smooth scrolling, and the picker with `config.picker = "snacks"` | `snacks` (scrolling: `smooth_scroll`, off by default) |
| [todo-comments.nvim](https://github.com/folke/todo-comments.nvim) | Highlight and list TODO comments | `todo_comments` |

## Finding things

| Plugin | Purpose | Flag |
|--------|---------|------|
| [telescope.nvim](https://github.com/nvim-telescope/telescope.nvim) | Fuzzy finder (the default `config.picker`; not loaded with `"snacks"`) | `telescope` |
| [telescope-fzf-native.nvim](https://github.com/nvim-telescope/telescope-fzf-native.nvim) | Faster sorting for Telescope | `telescope_fzf_native` |
| [telescope_find_directories](https://github.com/artart222/telescope_find_directories) | Find directories (`<leader>fd`) | `telescope_find_directories` |

## LSP, completion, formatting

| Plugin | Purpose | Flag |
|--------|---------|------|
| [nvim-lspconfig](https://github.com/neovim/nvim-lspconfig) | Server configurations | `nvim_lspconfig` |
| [mason.nvim](https://github.com/mason-org/mason.nvim) | Installs servers, formatters, linters, debuggers | `mason` |
| [mason-lspconfig.nvim](https://github.com/mason-org/mason-lspconfig.nvim) | `:LspInstall`, enables installed servers | `mason_lspconfig` |
| [blink.cmp](https://github.com/saghen/blink.cmp) | Completion and signature help | `blink_cmp` |
| [LuaSnip](https://github.com/L3MON4D3/LuaSnip) | Snippet engine | `luasnip` |
| [friendly-snippets](https://github.com/rafamadriz/friendly-snippets) | Snippet collection | `friendly_snippets` |
| [lspsaga.nvim](https://github.com/nvimdev/lspsaga.nvim) | LSP UI (code actions, hover, rename); off by default since 2.3 | `lspsaga` (default `true`) |
| [outline.nvim](https://github.com/hedyhli/outline.nvim) | Symbol outline | `outline` |
| [trouble.nvim](https://github.com/folke/trouble.nvim) | Diagnostics list | `trouble` |
| [conform.nvim](https://github.com/stevearc/conform.nvim) | Formatting | `conform` |
| [nvim-lint](https://github.com/mfussenegger/nvim-lint) | Linting | `lint` |
| [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter) (`main`) | Syntax highlighting and indent | `treesitter` |
| [nvim-lsp-file-operations](https://github.com/antosha417/nvim-lsp-file-operations) | Renaming a file in neo-tree updates imports through the LSP | `lsp_file_operations` |
| [rustaceanvim](https://github.com/mrcjkb/rustaceanvim) | Starts rust-analyzer, `:RustLsp` (only with the `rust` pack) | the `rust` pack |
| [SchemaStore.nvim](https://github.com/b0o/SchemaStore.nvim) | JSON schemas for jsonls (`package.json`, `tsconfig.json`, ...); loads when jsonls starts (only with the `web` pack) | `schemastore` (with the `web` pack) |

## Editing

| Plugin | Purpose | Flag |
|--------|---------|------|
| [ts-comments.nvim](https://github.com/folke/ts-comments.nvim) | Treesitter-aware comment strings | `ts_comments` |
| [nvim-surround](https://github.com/kylechui/nvim-surround) | Add, change and delete surroundings | `surround` |
| [nvim-autopairs](https://github.com/windwp/nvim-autopairs) | Auto-close brackets and quotes | `autopairs` |
| [nvim-ts-autotag](https://github.com/windwp/nvim-ts-autotag) | Auto-close and rename HTML/JSX tags | `nvim_ts_autotag` |
| [vim-matchup](https://github.com/andymass/vim-matchup) | Better `%` matching | `vim_matchup` |
| [flash.nvim](https://github.com/folke/flash.nvim) | Jump with `s` / `S` (`f`, `t` and `/` unchanged); the editing [extra](extras.md), off by default | `config.extras.editing`, then `flash` |
| [nvim-treesitter-textobjects](https://github.com/nvim-treesitter/nvim-treesitter-textobjects) (`main`) | Function, class and parameter text objects and moves; editing extra | `config.extras.editing`, then `treesitter_textobjects` |
| [grug-far.nvim](https://github.com/MagicDuck/grug-far.nvim) | Search and replace in the project (`<leader>fr`); editing extra | `config.extras.editing`, then `grug_far` |
| [xmap.nvim](https://github.com/ivantokar/xmap.nvim) | A code minimap beside the window (`<leader>Mm`); the minimap [extra](extras.md#minimap-extra), off by default | `config.extras.minimap`, then `xmap` |
| [VimTeX](https://github.com/NvimTeX/vimtex) | SyncTeX search, conceal, text objects, compile and view for LaTeX, next to texlab; the VimTeX [extra](extras.md#vimtex-extra), off by default | `extras.vimtex`, then `extras.vimtex.vimtex` |
| [herald.nvim](https://github.com/lesnik2u/herald.nvim) | Floating file name label in each window; the herald [extra](extras.md#herald-extra), off by default | `extras.herald`, then `extras.herald.herald` |
| [better-escape.nvim](https://github.com/max397574/better-escape.nvim) | Leave insert mode with a two-key sequence such as `jk` (the plugin's defaults; off in CodeArt by default) | `better_escape` |

## AI

| Plugin | Purpose | Flag |
|--------|---------|------|
| [codecompanion.nvim](https://github.com/olimorris/codecompanion.nvim) | LLM chat (`<leader>aa`) and inline edits (`<leader>ai`); the AI [extra](extras.md), off by default (see [AI](ai.md)) | `config.extras.ai`, then `codecompanion` |

## Notebooks

| Plugin | Purpose | Flag |
|--------|---------|------|
| [jupytext.nvim](https://github.com/GCBallesteros/jupytext.nvim) | Open and save `.ipynb` files as text; the notebooks [extra](extras.md), off by default (see [Notebooks](notebooks.md)) | `config.extras.notebooks`, then `jupytext` |
| [molten-nvim](https://github.com/benlubas/molten-nvim) | Run cells in a Jupyter kernel with the output under the cell (`<leader>j`); notebooks extra | `config.extras.notebooks`, then `molten` |
| [quarto-nvim](https://github.com/quarto-dev/quarto-nvim) | Quarto and Markdown cells; notebooks extra | `config.extras.notebooks`, then `quarto` |
| [otter.nvim](https://github.com/jmbuhr/otter.nvim) | LSP, completion and diagnostics inside code cells (a quarto-nvim dependency); notebooks extra | `config.extras.notebooks`, then `quarto` |

## Git and terminal

| Plugin | Purpose | Flag |
|--------|---------|------|
| [gitsigns.nvim](https://github.com/lewis6991/gitsigns.nvim) | Git signs, hunks, blame | `gitsigns` |
| [vim-fugitive](https://github.com/tpope/vim-fugitive) | Git commands | `fugitive` |
| [diffview-plus.nvim](https://github.com/dlyongemallo/diffview-plus.nvim) | Repo diff, file history and merge view (`<leader>gD`, `<leader>gH`); the git [extra](extras.md), off by default | `config.extras.git`, then `diffview` |
| [toggleterm.nvim](https://github.com/akinsho/toggleterm.nvim) | Terminal windows | `toggleterm` |

## Debugging

| Plugin | Purpose | Flag |
|--------|---------|------|
| [nvim-dap](https://github.com/mfussenegger/nvim-dap) | Debug Adapter Protocol client | `nvim_dap` |
| [nvim-dap-ui](https://github.com/rcarriga/nvim-dap-ui) | Debugger UI (default) | `nvim_dap_ui` |
| [nvim-dap-view](https://github.com/igorlfs/nvim-dap-view) | Debugger UI instead of nvim-dap-ui, with `config.debug.ui = "dap-view"` | `nvim_dap_ui` |
| [mason-nvim-dap.nvim](https://github.com/jay-babu/mason-nvim-dap.nvim) | Install debug adapters with Mason | `mason_nvim_dap` |

## Testing, running and sessions

| Plugin | Purpose | Flag |
|--------|---------|------|
| [overseer.nvim](https://github.com/stevearc/overseer.nvim) | Run and build project tasks (`<leader>R`, `:CodeArtRun`, `:CodeArtBuild`; see [Running and building](running.md)) | `overseer` |
| [neotest](https://github.com/nvim-neotest/neotest) | Run and debug tests (`<leader>T`, see [Testing](testing.md)) | `neotest` |
| [neotest-plenary](https://github.com/nvim-neotest/neotest-plenary), [neotest-python](https://github.com/nvim-neotest/neotest-python), [neotest-golang](https://github.com/fredrikaverpil/neotest-golang), [neotest-jest](https://github.com/nvim-neotest/neotest-jest), [neotest-vitest](https://github.com/marilari88/neotest-vitest), [neotest-ctest](https://github.com/orjangj/neotest-ctest), [neotest-java](https://github.com/rcasia/neotest-java), [neotest-kotlin](https://github.com/ajmal-amirzad/neotest-kotlin), [neotest-vstest](https://github.com/Nsidorenco/neotest-vstest) | Test adapters, installed only with their language pack | the language pack and `neotest` |
| [resession.nvim](https://github.com/stevearc/resession.nvim) | Sessions per folder, saved on quit and loaded by hand | `config.sessions.enabled` (off by default) |

## Themes

| Plugin | Colorscheme names | Flag |
|--------|-------------------|------|
| [nvim-enfocado](https://github.com/artart222/nvim-enfocado) | `enfocado` (default) | `nvim_enfocado` |
| [tokyonight.nvim](https://github.com/folke/tokyonight.nvim) | `tokyonight`, `tokyonight-night`, `-storm`, `-moon`, `-day` | `tokyonight` |
| [vim-nightfly-guicolors](https://github.com/bluz71/vim-nightfly-guicolors) | `nightfly` | `nightfly` |
| [vim-moonfly-colors](https://github.com/bluz71/vim-moonfly-colors) | `moonfly` | `moonfly` |
| [nordic.nvim](https://github.com/AlexvZyl/nordic.nvim) | `nordic` (`nord` still works) | `nordic` |
| [onedark.nvim](https://github.com/navarasu/onedark.nvim) | `onedark` | `onedark` |
| [catppuccin](https://github.com/catppuccin/nvim) | `catppuccin` and its flavors (off by default) | `catppuccin` |

`M.additional_plugins` adds [vscode.nvim](https://github.com/Mofiqul/vscode.nvim) (`colorscheme vscode`) by default; set it to `{}` to drop it.

## Libraries

[plenary.nvim](https://github.com/nvim-lua/plenary.nvim) (flag `plenary`), [nui.nvim](https://github.com/MunifTanjim/nui.nvim) (for neo-tree) and [nvim-nio](https://github.com/nvim-neotest/nvim-nio) (for nvim-dap-ui) are installed as dependencies.

## Built in (no plugin)

| Feature | Flag |
|---------|------|
| Comment keymaps `gco`, `gcO`, `gcA`, block comments `gb`/`gbc`, `<leader>/` (on top of Neovim's `gc`/`gcc`) | `comment` |
| Create missing parent directories on save | `mkdir` |
| End-of-line hint for the active LSP parameter | `signature_hint` |
| Edge-aware split resizing (`<C-arrows>`) | `resize` |

## Plugin backend (experimental `vim.pack`) {#plugin-backend}

`lazy.nvim` remains the default plugin manager (`lazy-lock.json`). On Neovim 0.12+, you can test Neovim's built-in `vim.pack` backend opt-in via:

- `config.plugins_backend = "vim_pack"` (or `plugins.backend = "vim_pack"` in `schema_version = 3`), or
- `CODEART_PLUGINS_BACKEND=vim_pack nvim`.

Notes:

- `lazy-lock.json` and `nvim-pack-lock.json` are kept completely independent; switching backends never rewrites the other lockfile.
- CodeArt's adapter (`lua/codeart/pkg/vim_pack.lua`) filters `enabled = false`, flattens `dependencies` (leveraging Neovim 0.13 packspec where available), maps `build` hooks to `PackChanged`, and creates lightweight shims for `cmd`, `ft`, `event` and `keys`.
- Unsupported lazy.nvim-only fields (`cond`, `priority`, `version`, spec merging) emit one warning and are listed in `:checkhealth codeart`.

### Optional recipes {#recipes}

- **Floating UI for `vim.pack` ([pack-ui.nvim](https://github.com/jtprogru/pack-ui.nvim)):** add it in `user/plugins/pack-ui.lua` when trying `plugins.backend = "vim_pack"`:

```lua
return {
  "jtprogru/pack-ui.nvim",
  cmd = { "PackUI" },
  opts = {},
}
```

- **Searchable snippet picker ([snippet-picker.nvim](https://github.com/jo4086/snippet-picker.nvim)):** preview and expand LuaSnip / friendly-snippets entries (ideal with `config.picker = "snacks"`):

```lua
return {
  "jo4086/snippet-picker.nvim",
  dependencies = { "L3MON4D3/LuaSnip" },
  cmd = { "SnippetPicker" },
  opts = {},
}
```
