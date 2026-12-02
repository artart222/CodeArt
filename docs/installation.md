# Installation

Back up any existing Neovim config before installing.

## Requirements

- **Neovim 0.12+** (CodeArt refuses to load on older versions)
- **[`tree-sitter-cli`](https://github.com/tree-sitter/tree-sitter/tree/master/crates/cli) ≥ 0.26.1** on `PATH`, to build the treesitter parsers (OS package manager, the [release binary](https://github.com/tree-sitter/tree-sitter/releases) or cargo)
- Git, a C compiler, make, ripgrep, fd, unzip
- Node.js and Python 3 (with `venv`) for the language servers Mason installs with npm or pip, such as basedpyright for Python
- A [Nerd Font](https://www.nerdfonts.com/) in the terminal (the installers add JetBrains Mono Nerd Font)

The installers below set all of this up. They are tested on every change to `main` and once a week (see [Tested systems](#tested-systems)).

## Linux and macOS

```bash
git clone https://github.com/artart222/CodeArt ~/.config/nvim
bash ~/.config/nvim/installer/linux-mac.sh
```

The script finds your package manager (apt, dnf, pacman, zypper, apk, emerge or Homebrew), installs what is missing and asks for your password through `sudo` (run it as root in a container). It takes a few minutes. Then continue with [After install](#after-install).

When your distribution's Neovim is older than 0.12, or its tree-sitter CLI older than 0.26.1, the script downloads the official release instead: Neovim to `~/.local/share/codeart/nvim`, linked as `~/.local/bin/nvim`, and the CLI to `~/.local/bin/tree-sitter` (glibc Linux on x86_64 and arm64). Make sure `~/.local/bin` is on your `PATH`; the script reminds you when it put something there:

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc   # or ~/.zshrc
```

Set `CODEART_SKIP_FONT=1` to skip the Nerd Font download (for example on a server you reach over SSH; the font belongs on the computer running your terminal).

### Ubuntu and Debian

Ubuntu 24.04 ships Neovim 0.9 and Debian 13 ships 0.10, so the script installs the Neovim release in `~/.local/bin` (above) and the tree-sitter CLI the same way. Debian and Ubuntu call fd `fdfind`; the script links it as `~/.local/bin/fd`. It also installs `python3-venv`, which Mason needs for Python tools.

### Fedora

Everything comes from dnf (Neovim 0.12, `tree-sitter-cli`, `fd-find`, ...).

### Arch Linux

Everything comes from pacman.

### Alpine

Everything comes from apk, including `lua-language-server`: Mason's builds of it need glibc, so on musl systems CodeArt uses a language server or tool that is already on `PATH` instead of installing Mason's (`:CodeArtLanguages` marks it "(system)"). Other Mason tools with glibc-only builds need the same: install them with apk.

### openSUSE and Gentoo

The script supports zypper and emerge, but they are not tested in CI. If something is missing, `:checkhealth codeart` shows the install command for your system.

### macOS

The script installs [Homebrew](https://brew.sh) if it is missing and installs everything with it. The C compiler comes from Apple's command line tools (`xcode-select --install`).

## Windows

Open PowerShell **as administrator**:

```powershell
git clone https://github.com/artart222/CodeArt $HOME\AppData\Local\nvim
powershell.exe -executionpolicy bypass -file $HOME\AppData\Local\nvim\installer\windows.ps1
```

The script installs [Chocolatey](https://chocolatey.org) if it is missing, then Neovim, Git, Python, Node.js, MinGW (gcc), make, 7zip, ripgrep, fd, the tree-sitter CLI and JetBrains Mono Nerd Font. Open a new terminal afterwards so the updated `PATH` is used.

## Install the requirements yourself

If you prefer not to run the installer, install the [requirements](#requirements) with your package manager, for example:

| System | Command |
|--------|---------|
| Fedora | `sudo dnf install neovim tree-sitter-cli git gcc make ripgrep fd-find unzip nodejs npm python3 python3-pip` |
| Arch | `sudo pacman -S neovim tree-sitter-cli git gcc make ripgrep fd unzip nodejs npm python python-pip` |
| Alpine | `apk add neovim tree-sitter-cli git gcc musl-dev make ripgrep fd unzip nodejs npm python3 py3-pip lua-language-server` |
| macOS | `brew install neovim tree-sitter-cli git ripgrep fd node python` |
| Windows | `choco install neovim tree-sitter git mingw make ripgrep fd nodejs python 7zip` (as administrator) |
| Ubuntu, Debian | `sudo apt install git gcc make ripgrep fd-find unzip nodejs npm python3 python3-venv`, plus Neovim 0.12+ and tree-sitter CLI 0.26.1+ from their release pages |

## Tested systems

The [Install workflow](https://github.com/artart222/CodeArt/actions/workflows/install.yml) runs a fresh install like the one above, on every change to `main` and once a week, on Ubuntu 24.04, Debian stable, Fedora, Arch Linux and Alpine (containers), macOS and Windows: it clones CodeArt into the config folder, runs the installer, installs the plugins, installs the `lua` and `python` packs with `:CodeArtLanguages install`, checks that their language servers start, and fails when `:checkhealth codeart` reports an error or the install changed a tracked file. You can run the same steps in a container with `scripts/ci/fresh_install.sh` (see the comment at the top of `.github/workflows/install.yml`).

## After install

1. Open Neovim and wait while lazy.nvim installs the plugins (it installs the versions in `lazy-lock.json`)
2. Restart Neovim
3. Run `:CodeArtSetup` to pick your languages, theme and plugins (see [Setup wizard](setup.md)), then restart once more; the tools for your languages install in the background
4. Run `:checkhealth codeart` to see if anything is missing; it shows the install command for your system

If icons look wrong, set your terminal font to a Nerd Font (e.g. JetBrains Mono Nerd Font).

## Try CodeArt without replacing your config

Neovim reads its config from `~/.config/$NVIM_APPNAME` (and keeps plugins, state and cache under the same name), so you can run CodeArt next to your current setup:

```bash
git clone https://github.com/artart222/CodeArt ~/.config/codeart
NVIM_APPNAME=codeart nvim
```

On first start lazy.nvim installs the plugins; restart once it is done. The requirements above still apply; the installer scripts are not needed for this, but you have to install Neovim, `tree-sitter-cli`, ripgrep, fd and a Nerd Font yourself.

To make it permanent, add an alias such as `alias codeart='NVIM_APPNAME=codeart nvim'` to your shell config. On Windows (PowerShell), clone to `$HOME\AppData\Local\codeart` and run `$env:NVIM_APPNAME = "codeart"; nvim`.

## Update

Run `:CodeArtUpdate` inside Neovim. It updates CodeArt, its plugins, the Mason tools and the treesitter parsers, not Neovim itself. See [Update](update.md).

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

For an `NVIM_APPNAME=codeart` install, replace `nvim` with `codeart` in those paths. Back up the `user/` folder first if you want to keep your settings, plugins and key maps. Tools the installer scripts added (Neovim, ripgrep, fd, fonts, ...) are left in place; remove them with your package manager if you no longer need them.
