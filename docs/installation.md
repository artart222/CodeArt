# Installation

Back up any existing Neovim config before installing.

## Requirements

- **Neovim 0.12+** (CodeArt refuses to load on older versions)
- **[`tree-sitter-cli`](https://github.com/tree-sitter/tree-sitter/tree/master/crates/cli) ≥ 0.26.1** on `PATH` (OS package manager / cargo — **not** the npm package)
- Git, a C compiler, make, ripgrep, fd (installers try to provide these)
- A [Nerd Font](https://www.nerdfonts.com/) in the terminal (JetBrains Mono is installed by default)

## Linux and macOS

```bash
git clone https://github.com/artart222/CodeArt ~/.config/nvim
chmod +x ~/.config/nvim/installer/linux-mac.sh
exec ~/.config/nvim/installer/linux-mac.sh
```

### Debian

Stock Debian `neovim` is often too old for 0.12. The installer prints a **red** notice and skips installing Neovim. Install Neovim 0.12+ yourself (testing/backports, AppImage, or [GitHub releases](https://github.com/neovim/neovim/releases)), then continue.

## Windows

Open PowerShell **as administrator**:

```powershell
git clone https://github.com/artart222/CodeArt $HOME\AppData\Local\nvim
powershell.exe -executionpolicy bypass -file $HOME\AppData\Local\nvim\installer\windows.ps1
```

## After install

1. Open Neovim
2. Run `:Lazy sync`
3. Restart Neovim
4. Run `:CodeArtSetup` to pick your languages, theme and plugins (see [Setup wizard](setup.md)), then restart once more
5. Run `:checkhealth codeart` to see if any external tool is missing; it shows the install command for your system
6. Install language tools as needed — see [LSP, formatting and Treesitter](lsp-treesitter.md)

If icons look wrong, set your terminal font to a Nerd Font (e.g. JetBrains Mono Nerd Font).

## Try CodeArt without replacing your config

Neovim reads its config from `~/.config/$NVIM_APPNAME` (and keeps plugins, state and cache under the same name), so you can run CodeArt next to your current setup:

```bash
git clone https://github.com/artart222/CodeArt ~/.config/codeart
NVIM_APPNAME=codeart nvim
```

On first start lazy.nvim installs the plugins. Run `:Lazy sync`, then restart. The requirements above still apply; the installer scripts are not needed for this, but you have to install Neovim, `tree-sitter-cli`, ripgrep, fd and a Nerd Font yourself.

To make it permanent, add an alias such as `alias codeart='NVIM_APPNAME=codeart nvim'` to your shell config. On Windows (PowerShell), clone to `$HOME\AppData\Local\codeart` and run `$env:NVIM_APPNAME = "codeart"; nvim`.

## Update

Run `:CodeArtUpdate` inside Neovim. It updates CodeArt and its plugins (`git fetch` + fast-forward, then `:Lazy sync`), not Neovim itself. See [Update](update.md).

## Uninstall

CodeArt has no uninstaller. Remove the config folder and the folders Neovim created for it:

```bash
# Linux and macOS (default install in ~/.config/nvim)
rm -rf ~/.config/nvim ~/.local/share/nvim ~/.local/state/nvim ~/.cache/nvim
```

```powershell
# Windows
Remove-Item -Recurse -Force $HOME\AppData\Local\nvim, $HOME\AppData\Local\nvim-data
```

For an `NVIM_APPNAME=codeart` install, replace `nvim` with `codeart` in those paths. Back up `codeart_settings.lua` first if you want to keep your settings. Tools the installer scripts added (Neovim, ripgrep, fd, fonts, ...) are left in place; remove them with your package manager if you no longer need them.
