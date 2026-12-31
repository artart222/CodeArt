<h1 align="center">CodeArt</h1>

<p align="center"><b>A complete Neovim IDE: clone it, pick your languages, start coding.</b></p>

<p align="center">
  <img src="docs/assets/hero.gif" alt="CodeArt in a Python project: the dashboard, Telescope file search with preview, neo-tree, LSP completion with signature help, an LSP diagnostic, and the live theme picker" width="900">
</p>

<div align="center">
  <a href="https://github.com/artart222/CodeArt/blob/main/LICENSE">
    <img src="https://img.shields.io/github/license/artart222/CodeArt?color=important&style=flat-square" alt="License">
  </a>

  <a href="https://github.com/artart222/CodeArt/actions/workflows/ci.yml">
    <img src="https://img.shields.io/github/actions/workflow/status/artart222/CodeArt/ci.yml?branch=main&label=CI&style=flat-square" alt="CI status">
  </a>

  <a href="https://github.com/artart222/CodeArt/actions/workflows/install.yml">
    <img src="https://img.shields.io/github/actions/workflow/status/artart222/CodeArt/install.yml?branch=main&label=fresh%20install%20(Linux%2C%20Windows)&style=flat-square" alt="Fresh install tests on Linux and Windows">
  </a>

  <a href="https://github.com/artart222/CodeArt/actions/workflows/install-macos.yml">
    <img src="https://img.shields.io/github/actions/workflow/status/artart222/CodeArt/install-macos.yml?branch=main&label=fresh%20install%20(macOS)&style=flat-square" alt="Fresh install tests on macOS">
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
  <a href="https://artart222.github.io/CodeArt/">Documentation</a> ·
  <a href="https://artart222.github.io/CodeArt/installation/">Install</a> ·
  <a href="https://artart222.github.io/CodeArt/configuration/">Configuration</a> ·
  <a href="https://artart222.github.io/CodeArt/keymaps/">Key maps</a> ·
  <a href="https://github.com/artart222/CodeArt/wiki">Wiki</a> ·
  <a href="https://artart222.github.io/CodeArt/fa/">فارسی</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="#donate">Donate</a>
</p>

> [!NOTE]
> **v3.0.0-beta.2 is available to test.** It is a pre-release: schema v3 is the default, and existing v2 settings keep working. beta.2 fixes a beta.1 bug where migration could drop `lsp.setup` and `hooks.after`. See the [v3.0.0-beta.2 release](https://github.com/artart222/CodeArt/releases/tag/v3.0.0-beta.2) and [Migrating](docs/migration.md). Share your feedback in the [v3 migration discussion](https://github.com/artart222/CodeArt/discussions/115).

## Quick start

You need Neovim 0.12+ and git (the [installers](#install) set up everything else).

1. **Clone** CodeArt as your Neovim config (back up `~/.config/nvim` first):

   ```bash
   git clone https://github.com/artart222/CodeArt ~/.config/nvim
   ```

2. **Run the setup wizard.** Open `nvim`, wait for the plugins to install, then run `:CodeArtSetup`. Pick your languages, a theme (previewed live as you move through the list), the picker, the file tree and optional plugins. It shows the resulting `user/settings.lua` and writes it only when you confirm. Restart Neovim.
3. **Start coding.** Open a project; language servers, formatters and parsers for the languages you picked install on their own. `:checkhealth codeart` tells you if a program is missing and how to install it on your system, and `:CodeArtUpdate` keeps everything up to date.

## Why CodeArt?

- **Works out of the box.** LSP, completion, formatting, linting, treesitter, debugging, git, a file tree, a fuzzy finder, a terminal and themes are set up and lazy-loaded. Installers for Linux, macOS and Windows install Neovim's helpers (ripgrep, fd, a Nerd Font, ...) where they can.
- **Language packs.** `languages = { "python", "web", "lua" }` sets up the language servers, formatter, linter, treesitter parsers, debugger and test runner for each language and installs them with Mason in the background. 29 packs ship with CodeArt (Python, JavaScript/TypeScript, Vue, Lua, Go, Rust, C/C++, Java, Kotlin, C#, Swift, PHP, Ruby, Elixir, Erlang, Dart/Flutter, Zig, R, Clojure/Lisp, SQL, Bash, PowerShell, Terraform, Nix, LaTeX/Typst, Markdown, YAML, TOML, Docker), and you can add your own.
- **Your files in one folder.** Your settings (`user/settings.lua`), plugin specs (`user/plugins/`), language packs, key maps and autocmds live in `user/`, which git ignores; the settings are merged over CodeArt's defaults. `:CodeArtUpdate` never conflicts with it, backs up and restores local edits to tracked files, and `:CodeArtUpdate rollback` goes back if an update breaks something.
- **Few surprises.** Unknown or misspelled settings get a warning with a suggestion, renamed settings keep working with a one-time notice, and `:checkhealth codeart` checks your setup.
- **Lean.** Where Neovim 0.12 does the job itself (commenting, LSP keys, signature help), CodeArt uses it instead of another plugin. Startup to the dashboard takes about 22 ms (see [startup time](#startup-time)).
- **Documented.** A [docs site](https://artart222.github.io/CodeArt/), a [wiki](https://github.com/artart222/CodeArt/wiki), a [Persian edition](https://artart222.github.io/CodeArt/fa/) and a key map page generated from the real key maps.

## Features

| Area | What you get |
| --- | --- |
| Language packs | One setting per language: servers, formatter, linter, parsers and debugger, installed with Mason (`:CodeArtLanguages`). Built in: `lua` (default), `python`, `web`, `go`, `rust`, `cpp`, `java`, `csharp`, `kotlin`, `php`, `ruby`, `elixir`, `erlang`, `dart`, `vue`, `zig`, `sql`, `bash`, `powershell`, `terraform`, `nix`, `tex`, `markdown`, `yaml`, `toml`, `docker` ([Language packs](https://artart222.github.io/CodeArt/language-packs/)) |
| Completion and LSP | [blink.cmp](https://github.com/saghen/blink.cmp) with documentation and signature help, [mason.nvim](https://github.com/mason-org/mason.nvim) to install servers (`:LspInstall <server>`), Neovim's built-in LSP UI, and an end-of-line hint for the parameter you are typing |
| Formatting and linting | [conform.nvim](https://github.com/stevearc/conform.nvim) (format on save, LSP fallback) and [nvim-lint](https://github.com/mfussenegger/nvim-lint) |
| Syntax | [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter) (`main` branch) highlighting, [ts-comments.nvim](https://github.com/folke/ts-comments.nvim), auto-pairs and auto-tags |
| Finding things | [Telescope](https://github.com/nvim-telescope/telescope.nvim) or the [snacks.nvim](https://github.com/folke/snacks.nvim) picker (`config.picker`) for files, grep, buffers, git and colorschemes |
| Files and buffers | [neo-tree](https://github.com/nvim-neo-tree/neo-tree.nvim), [bufferline](https://github.com/akinsho/bufferline.nvim), [lualine](https://github.com/nvim-lualine/lualine.nvim) and a [dashboard](https://github.com/nvimdev/dashboard-nvim) |
| Git | [gitsigns](https://github.com/lewis6991/gitsigns.nvim) hunks, blame and diff, plus git pickers; diffview-plus with the git extra |
| Debugging | [nvim-dap](https://github.com/mfussenegger/nvim-dap) with [nvim-dap-ui](https://github.com/rcarriga/nvim-dap-ui) or, opt-in, [nvim-dap-view](https://github.com/igorlfs/nvim-dap-view) (`config.debug.ui`); adapters come with the language packs, and `F5`/`F9`/`F10`/`F11` work as in other IDEs ([Debugging](https://artart222.github.io/CodeArt/debugging/)) |
| Testing | [neotest](https://github.com/nvim-neotest/neotest) with an adapter per language pack: run the nearest test, the file or the project, watch a file, and debug a test (`<leader>T`, `:CodeArtTest`; [Testing](https://artart222.github.io/CodeArt/testing/)) |
| Running and building | [overseer.nvim](https://github.com/stevearc/overseer.nvim) runs Makefile, npm, Cargo, Go, Just and VS Code tasks: `<leader>Rb` builds, `<leader>Rr` reruns the last task (`:CodeArtRun`, `:CodeArtBuild`; [Running and building](https://artart222.github.io/CodeArt/running/)) |
| Extras | Opt-in groups, off by default: editing ([flash](https://github.com/folke/flash.nvim) on `s`/`S`, treesitter text objects, [grug-far](https://github.com/MagicDuck/grug-far.nvim) search and replace), git ([diffview-plus](https://github.com/dlyongemallo/diffview-plus.nvim)), notebooks (run Jupyter notebooks with [molten](https://github.com/benlubas/molten-nvim) and [jupytext](https://github.com/GCBallesteros/jupytext.nvim)) and android (Gradle tasks, the device, logcat and the emulator for Android apps on `<leader>A`) ; herald ([herald.nvim](https://github.com/lesnik2u/herald.nvim), a file name label in each window) ([Extras](https://artart222.github.io/CodeArt/extras/)) |
| Sessions | Opt-in [resession.nvim](https://github.com/stevearc/resession.nvim) sessions per folder, saved when you quit and loaded only when you ask (`<leader>sl`) |
| Editing | Built-in `gc` commenting plus block comments (`gb`), [nvim-surround](https://github.com/kylechui/nvim-surround), [vim-matchup](https://github.com/andymass/vim-matchup), edge-aware split resizing |
| Terminal | [toggleterm](https://github.com/akinsho/toggleterm.nvim) (`<C-t>`), with LazyGit, Python and Node terminals when installed |
| Focus | Zen mode and buffer zoom from snacks.nvim, optional smooth scrolling |
| Themes | Enfocado (default), Tokyonight, Nightfly, Moonfly, Nordic, Onedark and Catppuccin, with a live-preview picker (`<leader>cp`) |
| Help | [which-key](https://github.com/folke/which-key.nvim) for every leader map, [Trouble](https://github.com/folke/trouble.nvim) and a symbol outline |

The full list is on the [Plugins](https://artart222.github.io/CodeArt/plugins/) page.

## Screenshots

<p align="center">
  <img src="docs/assets/screenshots/editor-diagnostics.png" alt="Editing Python: neo-tree, the basedpyright diagnostic for a misspelled attribute, git and LSP status in the statusline (Tokyonight theme)" width="900">
</p>

| | |
| --- | --- |
| ![Dashboard with the default Enfocado theme](docs/assets/screenshots/dashboard.png) | ![LSP completion with documentation and diagnostics](docs/assets/screenshots/lsp-completion.png) |
| Dashboard (Enfocado, the default theme) | Completion with documentation, and LSP diagnostics in the statusline |
| ![Telescope file search with preview, Tokyonight theme](docs/assets/screenshots/picker-telescope.png) | ![The snacks.nvim picker, Onedark theme](docs/assets/screenshots/picker-snacks.png) |
| Telescope (Tokyonight) | The snacks.nvim picker with `config.picker = "snacks"` (Onedark) |
| ![neo-tree, git signs, bufferline and statusline, Nordic theme](docs/assets/screenshots/file-tree.png) | ![which-key showing the LSP maps, Nightfly theme](docs/assets/screenshots/which-key.png) |
| neo-tree, git signs and the statusline (Nordic) | which-key after `<leader>l` (Nightfly) |

## How it compares

All of these are good choices; they suit different people.

| | Model | What you edit | Updates |
| --- | --- | --- | --- |
| **CodeArt** | A complete config you clone into `~/.config/nvim` | The git-ignored `user/` folder: `settings.lua`, plugin specs in `plugins/`, `keymaps.lua`, `autocmds.lua` | `:CodeArtUpdate` (git fast-forward, then the pinned plugin versions, Mason tools and parsers) |
| [LazyVim](https://github.com/LazyVim/LazyVim) | A plugin imported by a starter config | Your own `lua/config/` and `lua/plugins/` files; language packs through `:LazyExtras` | `:Lazy update` |
| [AstroNvim](https://github.com/AstroNvim/AstroNvim) | A plugin imported by a template config, with versioned releases | Plugin specs in your config; community bundles from AstroCommunity | `:Lazy update`, within the pinned major version |
| [NvChad](https://github.com/NvChad/NvChad) | A plugin imported by a starter config, with its own UI and theme engine (base46) | `chadrc.lua` and your own plugin specs | `:Lazy update` |
| [kickstart.nvim](https://github.com/nvim-lua/kickstart.nvim) | Not a distro: a small, fully commented single-file starting point | Everything; you own every line | You merge upstream changes yourself |

Pick CodeArt if you want a full IDE with your changes in one folder and installers that work the same on Linux, macOS and Windows. Moving from LunarVim or another config? See [Coming from another config](https://artart222.github.io/CodeArt/coming-from/). Pick LazyVim, AstroNvim or NvChad if you would rather import a distro as a plugin into a config you own, and kickstart.nvim if you want to build your own config and learn how it works.

## Install

Requires **Neovim 0.12+**, git, a C compiler, [`tree-sitter-cli`](https://github.com/tree-sitter/tree-sitter/tree/master/crates/cli) ≥ 0.26.1, ripgrep, fd and a [Nerd Font](https://www.nerdfonts.com/) (the installers download JetBrains Mono Nerd Font). Back up your current config first.

**Linux and macOS**

```bash
git clone https://github.com/artart222/CodeArt ~/.config/nvim
bash ~/.config/nvim/installer/linux-mac.sh
```

**Windows** (PowerShell as administrator)

```powershell
git clone https://github.com/artart222/CodeArt $HOME\AppData\Local\nvim
powershell.exe -executionpolicy bypass -file $HOME\AppData\Local\nvim\installer\windows.ps1
```

Then open Neovim, wait for the plugins to install, restart, run `:CodeArtSetup` to pick your languages, theme and plugins, and run `:checkhealth codeart`. On Ubuntu and Debian, whose Neovim is too old, the installer puts the official Neovim release in `~/.local/bin`; see [Installation](https://artart222.github.io/CodeArt/installation/) for every system. A fresh install is tested on Ubuntu, Debian, Fedora, Arch, Alpine, macOS and Windows on every change. To update later, run `:CodeArtUpdate` (`:CodeArtUpdate check` only shows what would change; see [Update](https://artart222.github.io/CodeArt/update/)). Coming from 2.4 or older and calling CodeArt modules such as `require("utils")` in your settings? Read [Migrating](https://artart222.github.io/CodeArt/migration/): they moved under `codeart.` in 2.5.

## Configure

`:CodeArtSetup` writes the common choices for you ([Setup wizard](https://artart222.github.io/CodeArt/setup/)); `:CodeArtConfig` opens `user/settings.lua` to edit it yourself. It only needs what you change:

```lua
local M = {}

M.languages = { "python", "web", "lua" } -- default: { "lua" }

M.disable_plugins = {
  catppuccin = false, -- turn on the Catppuccin themes
}

M.config = {
  picker = "snacks", -- or "telescope" (the default)
  colorscheme = "tokyonight",
}

return M
```

Some settings people often change:

- `languages`: the [language packs](https://artart222.github.io/CodeArt/language-packs/) to set up and install. `:CodeArtLanguages` shows what each one installed.
- `config.picker`: `"telescope"` (default) or `"snacks"` for the fuzzy finder, git pickers and `vim.ui.select` menus.
- `disable_plugins.<name> = true` turns a plugin off; `false` turns on the ones that are off by default, such as `lspsaga` (Neovim's built-in LSP UI is used instead), `catppuccin` and `smooth_scroll`.
- Your own lazy.nvim specs go in `user/plugins/*.lua` (or `additional_plugins`), key maps in `user/keymaps.lua` (or `extra_which_keys` for which-key), autocmds in `user/autocmds.lua`.
- `config.<plugin>` tables pass options to a plugin, for example `config.blink`, `config.conform` or `config.snacks`.

Every option is on the [Configuration](https://artart222.github.io/CodeArt/configuration/) page, and every key map on the [Key maps](https://artart222.github.io/CodeArt/keymaps/) page.

## Startup time

Measured on an Apple M5 Pro (macOS 27, Neovim 0.12.6, plugins installed, median of 10 runs, default Telescope picker; `config.picker = "snacks"` measures the same with 44 plugins in total):

| Start | lazy.nvim startup time | `nvim --headless --startuptime` | Plugins loaded |
| --- | --- | --- | --- |
| `nvim` (dashboard) | about 22 ms | about 17 ms | 4 of 47 |
| `nvim file.lua` | about 82 ms | about 77 ms | 21 of 47 |

Opening a file loads completion, LSP, treesitter, git signs and the statusline. Measure your own setup with `:Lazy profile` (`<leader>pp`) or `nvim --startuptime startup.log`. CI fails a change that makes startup slower than its [budget](https://artart222.github.io/CodeArt/contributing/#startup-budget) or loads more plugins at startup.

## Contributing

Bug reports, ideas and pull requests are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) and use the [issue templates](https://github.com/artart222/CodeArt/issues/new/choose). Questions and chat: [Discord](https://discord.gg/mhy9aK9Qzp). Releases follow the [release checklist](docs/release-checklist.md).

CodeArt is licensed under the [GPL-3.0](LICENSE).

<a id="donate"></a>

## Donate

CodeArt is free and built in my spare time. GitHub Sponsors is not available to developers living in Iran, so if CodeArt is useful to you, you can support it with a crypto donation to these wallets:

| Coin | Network | Address |
| --- | --- | --- |
| Bitcoin (BTC) | Bitcoin | `bc1qvsxstkpxwwsvmfyu2qf5jtsycq8vzwmk5ppkph` |
| Ethereum (ETH) | Ethereum Mainnet | `0x6EA724C78D52B1cA71966Bac7332F24FE3d62D39` |
| Tether (USDT) | **TRON (TRC20)** | `TSf87iFL6tzMALAym24RGfTvt5n3Vd51zK` |
| Tether (USDT) | **BNB Smart Chain (BEP-20 / BSC)** | `0x6EA724C78D52B1cA71966Bac7332F24FE3d62D39` |

> [!WARNING]
> Send each coin **only on the network listed** next to it. Coins sent on a different network (for example USDT sent on Ethereum instead of TRON, or USDT sent on Ethereum instead of BNB Smart Chain) can be lost permanently.

Only trust addresses shown in the official repository; the same list is in [DONATE.md](DONATE.md). Starring the repo and sharing CodeArt helps a lot too.
