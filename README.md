<h1 align="center">👨‍💻CodeArt:art:</h1>

<h3 align="center">
  <a href="#screenshots">:camera_flash: Screenshots</a>
  <a href="#installation">:construction: Installation</a>
  <a href="#update">⬆️📅 How to update CodeArt</a>
  <a href="#configuration">:gear: Configuration</a>
  <a href="#features">:sparkles: Important features</a>
  <a href="https://artart222.github.io/CodeArt/">:book: Docs</a>
  <a href="#support">:heart: Support</a>
</h3>

<div align="center">
  <a href="https://github.com/artart222/CodeArt/blob/main/LICENSE">
    <img src="https://img.shields.io/github/license/artart222/CodeArt?color=important&style=flat-square" alt="License">
  </a>

  <a href="https://github.com/artart222/CodeArt/releases">
    <img src="https://img.shields.io/github/v/release/artart222/CodeArt?style=flat-square" alt="Latest release">
  </a>

  <img src="https://img.shields.io/github/repo-size/artart222/CodeArt?style=flat-square" alt="Repo size">

  <a href="https://discord.gg/mhy9aK9Qzp">
    <img src="https://img.shields.io/badge/Discord-server-blue?style=flat-square" alt="Discord server">
  </a>

  <a href="https://github.com/artart222/CodeArt/issues">
    <img src="https://img.shields.io/github/issues/artart222/CodeArt?color=ff0000&style=flat-square" alt="Open issues">
  </a>

  <a href="https://github.com/artart222/CodeArt/pulse">
    <img src="https://img.shields.io/github/last-commit/artart222/CodeArt?color=blueviolet&style=flat-square" alt="Last commit">
  </a>
</div>

<p align="center">
  <img src="docs/assets/demo.gif" alt="CodeArt demo: dashboard, Telescope file search, neo-tree, LSP completion with signature help and the parameter hint, theme picker, zen mode" width="900">
</p>

<p align="center">
  :book: <b>Documentation: <a href="https://artart222.github.io/CodeArt/">artart222.github.io/CodeArt</a></b>
</p>

<a id="installation"></a>

## :construction: Install CodeArt easily

**_please backup any existing configuration files_**

🐧🍎 On linux and macOS:

```bash
git clone https://github.com/artart222/CodeArt ~/.config/nvim
chmod +x ~/.config/nvim/installer/linux-mac.sh
exec ~/.config/nvim/installer/linux-mac.sh
```

**_Debian and Ubuntu stable releases usually ship a Neovim older than 0.12. If `nvim --version` shows an older version, install a current build from the [official Neovim releases](https://github.com/neovim/neovim/releases) (tarball or AppImage)._**

**_Requires Neovim 0.12+ and [`tree-sitter-cli`](https://github.com/tree-sitter/tree-sitter/tree/master/crates/cli) ≥ 0.26.1 (install via your OS package manager, e.g. `brew install tree-sitter-cli` — not npm). After installation, open Neovim and run `:Lazy sync`, then reopen Neovim. Upgrade Neovim with your OS package manager if needed — CodeArt will refuse to load on older versions._**

🪟 on Windows:

**_please backup any existing configuration files_**

⚡🐚 open a powershell session as administrator and run this command:

```powershell
git clone https://github.com/artart222/CodeArt $HOME\AppData\Local\nvim
powershell.exe -executionpolicy bypass -file $HOME\AppData\Local\nvim\installer\windows.ps1
```

#### 🌲💺Σ🖥️ Install lsp and treesitter:

- You can install lsp for a language with `:LspInstall <language>`
- Install treesitter parsers with `:TSInstall <language>`, or set `config.treesitter.ensure_installed` in `codeart_settings.lua`. Update with `:TSUpdate`.

#### These NeoVim configurations use many Nerd Font icons. The installers download JetBrains Mono Nerd Font. If you see weird icons, set your terminal font to a Nerd Font.

<a id="configuration"></a>

## :gear: Configuration

Your settings live in **`codeart_settings.lua`** in the Neovim config folder, next to `init.lua` (`~/.config/nvim/codeart_settings.lua` on Linux and macOS, `$HOME\AppData\Local\nvim\codeart_settings.lua` on Windows).

- It is created from `user_settings.example.lua` the first time you start CodeArt.
- It is ignored by git, so `:CodeArtUpdate` never conflicts with your changes.
- It is merged over the built-in defaults, so it only needs the values you want to change:

```lua
local M = {}

M.disable_plugins = {
  catppuccin = false, -- enable the catppuccin colorschemes
}

M.config = {
  other_configs = function()
    vim.cmd("colorscheme tokyonight")
  end,
}

return M
```

See [docs/configuration.md](docs/configuration.md) for every option.

<a id="update"></a>

## ⬆️📅 How to update CodeArt:

`:CodeArtUpdate` updates **CodeArt config and plugins only** (`git fetch` + fast-forward, then `:Lazy sync`). It does **not** upgrade Neovim. Install or upgrade Neovim with your OS package manager (Homebrew, apt, pacman, winget, etc.).

#### Very important note: put customizations in `codeart_settings.lua` (next to `init.lua`). `:CodeArtConfig` opens it. It is created from `user_settings.example.lua` on first start, ignored by git, and merged over the defaults, so it only needs what you change. If tracked files have local changes, `:CodeArtUpdate` backs them up (a patch in `stdpath("state")/codeart/backups/` and a git stash), updates, and puts them back; see [Update](docs/update.md).

### Migrating to CodeArt 2.2 (new settings file)

If you edited `lua/user_settings.lua`, CodeArt asks on first start whether to copy your edits into `codeart_settings.lua` (your old file keeps working until you answer). You can also run `:CodeArtMigrateSettings` later. Afterwards run `git -C ~/.config/nvim checkout -- lua/user_settings.lua` so updates fast-forward cleanly. See [Configuration](docs/configuration.md).

- Run `:CodeArtUpdate` inside NeoVim
- Restart NeoVim
- Run `:MasonUpdate` and `:TSUpdate` if needed
- Restart NeoVim

If CodeArt reports that your Neovim is too old after an update, upgrade Neovim first, then reopen the editor.

### Migrating from CodeArt 1.x

If you customized `user_settings.lua` in 1.x (apply these renames in `codeart_settings.lua`):

- `config.null_ls` → `config.conform` and `config.lint` tables
- `config.cmp` → `config.blink`
- `config.nvim_tree` → `config.neo_tree`
- `disable_plugins.nvim_tree` → `neo_tree`
- `disable_plugins.null_ls` → `conform` and `lint`
- `disable_plugins.nvim_cmp` and `cmp_*` → `blink_cmp`

See [CHANGELOG.md](CHANGELOG.md) for the full list of breaking changes.

<a id="screenshots"></a>

## :camera_flash: Screenshots:

![Screenshot1](/utils/media/Screenshot1.png "Screenshots1")

### :art: Many themes!

<div align="center">

[Enfocado](https://github.com/artart222/nvim-enfocado) (default)
![Screenshot8](/utils/media/Screenshot8.png "Screenshots8")
[Tokyonight](https://github.com/folke/tokyonight.nvim) with storm style
![Screenshot2](/utils/media/Screenshot2.png "Screenshots2")
[Tokyonight](https://github.com/folke/tokyonight.nvim) with night style
![Screenshot3](/utils/media/Screenshot3.png "Screenshots3")
[Tokyonight](https://github.com/folke/tokyonight.nvim) with day style
![Screenshot4](/utils/media/Screenshot4.png "Screenshots4")
[Nightfly](https://github.com/bluz71/vim-nightfly-guicolors)
![Screenshot5](/utils/media/Screenshot5.png "Screenshots5")
[Moonfly](https://github.com/bluz71/vim-moonfly-colors)
![Screenshot6](/utils/media/Screenshot6.png "Screenshots6")
[Nordic](https://github.com/AlexvZyl/nordic.nvim)
![Screenshot7](/utils/media/Screenshot7.png "Screenshots7")
[Onedark](https://github.com/navarasu/onedark.nvim) with dark style
![Screenshot9](/utils/media/Screenshot9.png "Screenshots9")
[Onedark](https://github.com/navarasu/onedark.nvim) with darker style
![Screenshot10](/utils/media/Screenshot10.png "Screenshots10")
[Onedark](https://github.com/navarasu/onedark.nvim) with cool style
![Screenshot11](/utils/media/Screenshot11.png "Screenshots11")
[Onedark](https://github.com/navarasu/onedark.nvim) with deep style
![Screenshot12](/utils/media/Screenshot12.png "Screenshots12")
[Onedark](https://github.com/navarasu/onedark.nvim) with warm style
![Screenshot13](/utils/media/Screenshot13.png "Screenshots13")
[Onedark](https://github.com/navarasu/onedark.nvim) with warmer style
![Screenshot13](/utils/media/Screenshot14.png "Screenshots14")


[Catppuccin](https://github.com/catppuccin/nvim) is also included with all four of its flavors. It is disabled by default; enable it with `catppuccin = false` under `M.disable_plugins` in `codeart_settings.lua`.

</div>

<a id="features"></a>

## :sparkles: Features:

- 😴 Lazy-loaded plugins with [lazy.nvim](https://github.com/folke/lazy.nvim). Startup on an Apple M5 Pro (macOS 27, Neovim 0.12.6, plugins installed, median of 10 runs, default Telescope picker; `config.picker = "snacks"` measures the same with 44 plugins in total):

  | Start | lazy.nvim startup time | `nvim --headless --startuptime` | Plugins loaded |
  | --- | --- | --- | --- |
  | `nvim` (dashboard) | about 22 ms | about 17 ms | 4 of 47 |
  | `nvim file.lua` | about 82 ms | about 77 ms | 21 of 47 |

  Opening a file loads completion, LSP, treesitter, git signs and the statusline. Measure your own setup with `:Lazy profile` (`<leader>pp`) or `nvim --startuptime startup.log`.

- Σ🖥️ LSP code completion with documentation via [blink.cmp](https://github.com/saghen/blink.cmp), formatting with [conform.nvim](https://github.com/stevearc/conform.nvim) and linting with [nvim-lint](https://github.com/mfussenegger/nvim-lint)
  ![CodeCompletion](/utils/media/CodeCompletion.png "CodeCompletion")

- 🌲💺 [Treesitter](https://github.com/nvim-treesitter/nvim-treesitter) based code highlighting
  ![Treesitter](/utils/media/Treesitter.png "Treesitter")

- 🌳:card_file_box: [neo-tree](https://github.com/nvim-neo-tree/neo-tree.nvim) as file tree
  ![FileTree](/utils/media/FileTree.png "FileTree")

- 🚏🚌 [ToggleTerm](https://github.com/akinsho/toggleterm.nvim) as built in terminal
  ![Terminal](/utils/media/Terminal.png "Terminal")

- 🔭 [Fuzzy finder](https://github.com/nvim-telescope/telescope.nvim)
  ![Telescope](/utils/media/Telescope.png "Telescope")

- :white_check_mark: [TODO viewer](https://github.com/folke/todo-comments.nvim)
  ![TODO1](/utils/media/TODO.png "TODO")
  ![TODO2](/utils/media/TODO2.png "TODO2")

- :bookmark: [Symbol outline](https://github.com/hedyhli/outline.nvim)
  ![TagViewer](/utils/media/TagViewer.png "TagViewer")

- 💬 Commenting with Neovim's built-in `gc`/`gcc`, treesitter-aware via [ts-comments.nvim](https://github.com/folke/ts-comments.nvim), plus `gco`/`gcO`/`gcA` and block comments with `gb`/`gbc` (see [Key maps](docs/keymaps.md#comments))

- 🧘 Zen mode and buffer zoom via [snacks.nvim](https://github.com/folke/snacks.nvim) (`<leader>bz` / `<leader>bm`; see [Key maps](docs/keymaps.md#zen-and-zoom))

- 🤔🔑 [Whichkey](https://github.com/folke/which-key.nvim)
  ![Wichkey](/utils/media/Wichkey.png "Wichkey")

- ┇ [Status line](https://github.com/nvim-lualine/lualine.nvim) with git and lsp indicator + File manager and [bufferline](https://github.com/akinsho/bufferline.nvim) lsp indicator
  ![StatusLine](/utils/media/StatusLine.png "StatusLine")

<a id="contributing"></a>

## :handshake: Contributing

Bug reports, ideas, and pull requests are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md) and use the issue templates. For questions, join the [Discord server](https://discord.gg/mhy9aK9Qzp).

<a id="support"></a>

## :heart: Support

If CodeArt is useful to you, you can support its development with a crypto donation (USDT on TRC20, BTC, or ETH). GitHub Sponsors is not available to developers in Iran, so the addresses are listed in [DONATE.md](DONATE.md). Starring the repo and sharing it helps a lot too.
