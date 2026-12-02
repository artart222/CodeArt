# CodeArt

CodeArt is a general-purpose Neovim configuration (a "distro") written in Lua. It gives you a ready-to-use IDE-like setup — dashboard, file tree, fuzzy finder, LSP with completion, formatting and linting, treesitter highlighting, debugging, running tests, running and building your project, git integration and a set of themes — while keeping your own changes in a single settings file that updates never touch. Pick your languages with one setting (`languages = { "python", "web", "lua" }`) and the [language packs](language-packs.md) install their servers, formatters, linters, parsers, debuggers and test adapters for you.

![CodeArt demo](assets/demo.gif)

*Dashboard, Telescope file search, neo-tree, blink.cmp completion with signature help and the end-of-line parameter hint, the theme picker and zen mode.*

## Highlights

- **Fast startup:** plugins are managed by [lazy.nvim](https://github.com/folke/lazy.nvim) and lazy-loaded; versions are pinned in `lazy-lock.json`. On an Apple M5 Pro with Neovim 0.12.6, `nvim` starts in about 22 ms (4 plugins loaded) and `nvim file.lua` in about 82 ms (21 plugins), as reported by `:Lazy profile`.
- **LSP out of the box:** [mason.nvim](https://github.com/mason-org/mason.nvim) installs servers (`:LspInstall <server>`), [blink.cmp](https://github.com/saghen/blink.cmp) handles completion and signature help, and a built-in end-of-line hint shows the parameter you are typing.
- **Formatting and linting:** [conform.nvim](https://github.com/stevearc/conform.nvim) (format on save with LSP fallback) and [nvim-lint](https://github.com/mfussenegger/nvim-lint).
- **Treesitter** highlighting on the nvim-treesitter `main` branch.
- **Navigation:** [neo-tree](https://github.com/nvim-neo-tree/neo-tree.nvim), [Telescope](https://github.com/nvim-telescope/telescope.nvim), [bufferline](https://github.com/akinsho/bufferline.nvim), [which-key](https://github.com/folke/which-key.nvim) and a [dashboard](https://github.com/nvimdev/dashboard-nvim).
- **Editing:** built-in `gc` commenting plus block comments (`gb`), [nvim-surround](https://github.com/kylechui/nvim-surround), autopairs, auto-tags and [vim-matchup](https://github.com/andymass/vim-matchup).
- **Focus:** zen mode (`<leader>bz`) and buffer zoom (`<leader>bm`) from [snacks.nvim](https://github.com/folke/snacks.nvim), and optional smooth scrolling.
- **Themes:** Enfocado (default), Tokyonight, Nightfly, Moonfly, Nordic, Onedark and Catppuccin, with a live-preview picker (`<leader>cp`).
- **Your files in one folder:** `user/` (settings, plugin specs, language packs, key maps, autocmds) is ignored by git, and `user/settings.lua` is merged over the defaults, so `:CodeArtUpdate` never conflicts with your changes.

## Try it without touching your config

Neovim's `NVIM_APPNAME` gives CodeArt its own config, data, state and cache folders, so your current setup stays as it is:

```bash
git clone https://github.com/artart222/CodeArt ~/.config/codeart
NVIM_APPNAME=codeart nvim
```

See [Installation](installation.md) for the requirements and the full install.

## Where to go next

- [Installation](installation.md): requirements, install, update, uninstall
- [Configuration](configuration.md): the settings file and every option
- [Key maps](keymaps.md)
- [LSP, formatting and Treesitter](lsp-treesitter.md)
- [Themes](themes.md)
- [Plugins](plugins.md): what is included and the flag that turns each one off
- [Setup wizard](setup.md): `:CodeArtSetup` picks your languages, theme and plugins
- [Migrating to 2.2 – 2.8](migration.md): renamed settings, replaced plugins, moved modules, Rust options and the `user/` folder
- [Coming from another config](coming-from.md): LunarVim, LazyVim, AstroNvim, NvChad and kickstart.nvim settings in CodeArt
- [Running and building](running.md) and [Extras](extras.md)
- [Troubleshooting and FAQ](troubleshooting.md)
- [Contributing and donating](contributing.md)
- [فارسی](https://artart222.github.io/CodeArt/fa/): the main pages in Persian

CodeArt requires **Neovim 0.12+**. It is released under the [GPL-3.0 license](https://github.com/artart222/CodeArt/blob/main/LICENSE).
