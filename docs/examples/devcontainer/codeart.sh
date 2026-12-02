#!/usr/bin/env bash
# Install Neovim, CodeArt's requirements and CodeArt in a Debian or Ubuntu dev
# container, copy your user/ folder in (mounted at /tmp/codeart-user by
# devcontainer.json), and install the plugins. Safe to run again.
#   CODEART_REF      branch or tag to clone (default: main)
#   NVIM_VERSION     Neovim release (default: stable)
set -euo pipefail

ref=${CODEART_REF:-main}
version=${NVIM_VERSION:-stable}
config=${XDG_CONFIG_HOME:-$HOME/.config}/nvim

sudo apt-get update -q
sudo apt-get install -y -q git gcc make unzip curl ripgrep fd-find python3-venv
mkdir -p "$HOME/.local/bin"
[ -e "$HOME/.local/bin/fd" ] || ln -s "$(command -v fdfind)" "$HOME/.local/bin/fd"

case "$(uname -m)" in
  x86_64) arch=x86_64 ;;
  aarch64 | arm64) arch=arm64 ;;
  *) echo "unsupported architecture $(uname -m)" >&2; exit 1 ;;
esac
if ! command -v nvim >/dev/null || ! nvim --headless -c 'if has("nvim-0.12") | qa | else | cq | endif' 2>/dev/null; then
  curl -fsSL "https://github.com/neovim/neovim/releases/download/$version/nvim-linux-$arch.tar.gz" |
    sudo tar -xz -C /opt
  sudo ln -sf "/opt/nvim-linux-$arch/bin/nvim" /usr/local/bin/nvim
fi
command -v tree-sitter >/dev/null || sudo npm install -g tree-sitter-cli

[ -d "$config/.git" ] || git clone --depth 1 --branch "$ref" https://github.com/artart222/CodeArt "$config"
if [ -d /tmp/codeart-user ]; then
  mkdir -p "$config/user"
  cp -R /tmp/codeart-user/. "$config/user/"
fi

nvim --headless -c "Lazy! restore" -c qa
echo "CodeArt is ready: run nvim"
