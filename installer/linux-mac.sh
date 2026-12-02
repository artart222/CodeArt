#!/usr/bin/env bash
# Install CodeArt's system dependencies on Linux and macOS.
#
#   bash ~/.config/nvim/installer/linux-mac.sh
#
# Uses the system package manager (pacman, apt-get, dnf, zypper, apk, emerge
# or Homebrew). When the distribution's Neovim is older than 0.12, or its
# tree-sitter CLI older than 0.26.1, the official release binaries are put in
# ~/.local/bin instead (glibc Linux on x86_64 and arm64).
#
# Environment:
#   CODEART_SKIP_FONT=1  do not download JetBrainsMono Nerd Font
#   CODEART_LOCAL_DIR    where release binaries go (default ~/.local)

set -euo pipefail

NVIM_MIN="0.12.0"
TREE_SITTER_MIN="0.26.1"
LOCAL_DIR="${CODEART_LOCAL_DIR:-${HOME}/.local}"
LOCAL_BIN="${LOCAL_DIR}/bin"
PACKAGE_MANAGER=""
OS="$(uname)"

say() { printf '%s\n' "$*"; }
warn() { printf '\033[1;33m%s\033[0m\n' "$*" >&2; }
die() {
  printf '\033[1;31m%s\033[0m\n' "$*" >&2
  exit 1
}

# Root (containers, some servers) needs no sudo; everyone else does.
SUDO=""
if [[ "$OS" == "Linux" && "$(id -u)" -ne 0 ]]; then
  command -v sudo >/dev/null 2>&1 || die "sudo is needed to install packages (or run this script as root)."
  SUDO="sudo"
fi

if [[ "$OS" == "Linux" ]]; then
  if command -v pacman >/dev/null 2>&1; then
    PACKAGE_MANAGER="pacman"
  elif command -v apt-get >/dev/null 2>&1; then
    PACKAGE_MANAGER="apt-get"
  elif command -v dnf >/dev/null 2>&1; then
    PACKAGE_MANAGER="dnf"
  elif command -v zypper >/dev/null 2>&1; then
    PACKAGE_MANAGER="zypper"
  elif command -v apk >/dev/null 2>&1; then
    PACKAGE_MANAGER="apk"
  elif command -v emerge >/dev/null 2>&1; then
    PACKAGE_MANAGER="emerge"
  else
    die "No supported package manager found (pacman, apt-get, dnf, zypper, apk, emerge)."
  fi
elif [[ "$OS" == "Darwin" ]]; then
  PACKAGE_MANAGER="brew"
  if ! command -v brew >/dev/null 2>&1; then
    say "Homebrew is not installed. Installing Homebrew"
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    # Homebrew is not on PATH until the shell config is updated.
    if [[ -x /opt/homebrew/bin/brew ]]; then
      eval "$(/opt/homebrew/bin/brew shellenv)"
    elif [[ -x /usr/local/bin/brew ]]; then
      eval "$(/usr/local/bin/brew shellenv)"
    fi
  fi
else
  die "Unsupported OS: $OS"
fi

mkdir -p "$LOCAL_BIN"
case ":${PATH}:" in
  *":${LOCAL_BIN}:"*) ;;
  *) export PATH="${LOCAL_BIN}:${PATH}" ;;
esac

# Refresh the package index once.
case "$PACKAGE_MANAGER" in
  apt-get) $SUDO env DEBIAN_FRONTEND=noninteractive apt-get update -q ;;
  pacman) $SUDO pacman -Sy --noconfirm ;;
  zypper) $SUDO zypper --non-interactive refresh ;;
  apk) $SUDO apk update -q ;;
esac

# install_pkgs PKG... : install packages with the detected package manager.
install_pkgs() {
  [[ $# -gt 0 ]] || return 0
  say "Installing $*"
  case "$PACKAGE_MANAGER" in
    pacman) $SUDO pacman -S --needed --noconfirm "$@" ;;
    apt-get) $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y -q "$@" ;;
    dnf) $SUDO dnf install -y -q "$@" ;;
    zypper) $SUDO zypper --non-interactive install "$@" ;;
    apk) $SUDO apk add -q "$@" ;;
    emerge) $SUDO emerge --noreplace "$@" ;;
    brew) brew install "$@" ;;
  esac
}

# need BINARY PACMAN APT DNF ZYPPER APK EMERGE BREW
# Installs the package for this package manager unless BINARY is on PATH.
# "-" skips that package manager.
need() {
  local binary="$1" pkg=""
  if command -v "$binary" >/dev/null 2>&1; then
    say "$binary is installed."
    return 0
  fi
  case "$PACKAGE_MANAGER" in
    pacman) pkg="$2" ;;
    apt-get) pkg="$3" ;;
    dnf) pkg="$4" ;;
    zypper) pkg="$5" ;;
    apk) pkg="$6" ;;
    emerge) pkg="$7" ;;
    brew) pkg="$8" ;;
  esac
  if [[ -z "$pkg" || "$pkg" == "-" ]]; then
    say "No package for $binary on $PACKAGE_MANAGER; skipping."
    return 0
  fi
  # shellcheck disable=SC2086 # a slot may list several packages
  install_pkgs $pkg
}

# version_ge A B : true when version A >= version B (numeric x.y.z).
version_ge() {
  awk -v a="$1" -v b="$2" 'BEGIN {
    split(a, x, "."); split(b, y, ".")
    for (i = 1; i <= 3; i++) {
      if ((x[i] + 0) > (y[i] + 0)) exit 0
      if ((x[i] + 0) < (y[i] + 0)) exit 1
    }
    exit 0
  }'
}

nvim_version() {
  command -v nvim >/dev/null 2>&1 || return 0
  # sed reads all of the output: `head` would end the pipe early (SIGPIPE).
  nvim --version 2>/dev/null | sed -n -E '1s/^NVIM v?([0-9]+\.[0-9]+\.[0-9]+).*/\1/p' || true
}

tree_sitter_version() {
  command -v tree-sitter >/dev/null 2>&1 || return 0
  tree-sitter --version 2>/dev/null | sed -n -E '1s/^tree-sitter ([0-9]+\.[0-9]+\.[0-9]+).*/\1/p' || true
}

# Release binaries need glibc on x86_64 or arm64.
release_arch() {
  [[ "$OS" == "Linux" ]] || return 1
  if ldd --version 2>&1 | grep -qi musl; then
    return 1
  fi
  case "$(uname -m)" in
    x86_64 | amd64) echo "x86_64" ;;
    aarch64 | arm64) echo "arm64" ;;
    *) return 1 ;;
  esac
}

download() {
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL --retry 3 -o "$2" "$1"
  else
    wget -q -O "$2" "$1"
  fi
}

install_nvim_release() {
  local arch dir tmp
  arch="$(release_arch)" || return 1
  dir="${LOCAL_DIR}/share/codeart/nvim"
  tmp="$(mktemp -d)"
  say "Downloading the latest stable Neovim release (nvim-linux-${arch}.tar.gz) to ${dir}"
  download "https://github.com/neovim/neovim/releases/latest/download/nvim-linux-${arch}.tar.gz" "$tmp/nvim.tar.gz"
  rm -rf "$dir"
  mkdir -p "$dir"
  tar -xzf "$tmp/nvim.tar.gz" -C "$dir" --strip-components=1
  rm -rf "$tmp"
  ln -sfn "$dir/bin/nvim" "$LOCAL_BIN/nvim"
  hash -r
}

install_tree_sitter_release() {
  local arch tmp
  arch="$(release_arch)" || return 1
  [[ "$arch" == "x86_64" ]] && arch="x64"
  tmp="$(mktemp -d)"
  say "Downloading the latest tree-sitter CLI release (tree-sitter-linux-${arch}) to ${LOCAL_BIN}"
  download "https://github.com/tree-sitter/tree-sitter/releases/latest/download/tree-sitter-linux-${arch}.gz" "$tmp/ts.gz"
  gunzip -c "$tmp/ts.gz" >"$LOCAL_BIN/tree-sitter"
  chmod +x "$LOCAL_BIN/tree-sitter"
  rm -rf "$tmp"
  hash -r
}

install_font() {
  if [[ "${CODEART_SKIP_FONT:-0}" == "1" ]]; then
    say "CODEART_SKIP_FONT=1: not installing JetBrainsMono Nerd Font."
    return 0
  fi
  say "Downloading JetBrainsMono Nerd Font"
  local tmp font_dir
  tmp="$(mktemp -d)"
  download "https://github.com/ryanoasis/nerd-fonts/releases/download/v3.4.0/JetBrainsMono.zip" "$tmp/JetBrainsMono.zip"
  unzip -q -o "$tmp/JetBrainsMono.zip" -d "$tmp/JetBrainsMono"
  if [[ "$OS" == "Darwin" ]]; then
    font_dir="${HOME}/Library/Fonts"
  else
    font_dir="${HOME}/.local/share/fonts"
  fi
  mkdir -p "$font_dir"
  find "$tmp/JetBrainsMono" -type f -name 'JetBrainsMonoNerdFont-*.ttf' -exec cp {} "$font_dir/" \;
  rm -rf "$tmp"
  if command -v fc-cache >/dev/null 2>&1; then
    fc-cache -f >/dev/null
  fi
  say "Font installed in $font_dir. Select \"JetBrainsMono Nerd Font\" in your terminal."
}

say "Installing dependencies with $PACKAGE_MANAGER"

#    binary       pacman            apt-get                     dnf                   zypper              apk                  emerge                  brew
need curl         curl              curl                        curl                  curl                curl                 net-misc/curl           curl
need git          git               git                         git                   git                 git                  dev-vcs/git             git
need unzip        unzip             unzip                       unzip                 unzip               unzip                app-arch/unzip          -
need wget         wget              wget                        wget                  wget                wget                 net-misc/wget           wget
need gzip         gzip              gzip                        gzip                  gzip                gzip                 app-arch/gzip           -
need tar          tar               tar                         tar                   tar                 tar                  app-arch/tar            -
need gcc          gcc               gcc                         gcc                   gcc                 "gcc musl-dev"       sys-devel/gcc           -
need make         make              make                        make                  make                make                 dev-build/make          make
need rg           ripgrep           ripgrep                     ripgrep               ripgrep             ripgrep              sys-apps/ripgrep        ripgrep
need fd           fd                fd-find                     fd-find               fd                  fd                   sys-apps/fd             fd
need node         nodejs            nodejs                      nodejs                nodejs              nodejs               net-libs/nodejs         node
need npm          npm               npm                         npm                   npm                 npm                  -                       -
need python3      python            python3                     python3               python3             python3              -                       python
if [[ "$OS" == "Linux" ]]; then
  # Mason installs Python tools (basedpyright, debugpy) into a venv.
  case "$PACKAGE_MANAGER" in
    apt-get) install_pkgs python3-venv python3-pip ;;
    pacman) install_pkgs python-pip ;;
    dnf | zypper) install_pkgs python3-pip ;;
    apk) install_pkgs py3-pip ;;
  esac
  # Mason's lua-language-server needs glibc; Alpine packages a musl build, and
  # CodeArt uses a system tool instead of Mason's on musl systems.
  if [[ "$PACKAGE_MANAGER" == "apk" ]]; then
    need lua-language-server - - - - lua-language-server - -
  fi
  need fc-cache   fontconfig        fontconfig                  fontconfig            fontconfig          fontconfig           media-libs/fontconfig   -
  # Clipboard for X11; Wayland users want wl-clipboard as well.
  need xclip      xclip             xclip                       xclip                 xclip               xclip                x11-misc/xclip          -
fi

# Debian and Ubuntu ship fd as fdfind.
if ! command -v fd >/dev/null 2>&1 && command -v fdfind >/dev/null 2>&1; then
  ln -sf "$(command -v fdfind)" "$LOCAL_BIN/fd"
  say "Linked $LOCAL_BIN/fd -> $(command -v fdfind)"
fi

# Neovim 0.12+: the package manager's when it is new enough, else the release.
if [[ -z "$(nvim_version)" ]]; then
  need nvim neovim - neovim neovim neovim app-editors/neovim neovim
fi
v="$(nvim_version)"
if [[ -z "$v" ]] || ! version_ge "$v" "$NVIM_MIN"; then
  if [[ -n "$v" ]]; then say "Neovim $v is older than $NVIM_MIN."; fi
  install_nvim_release || die "Install Neovim $NVIM_MIN or newer yourself (https://github.com/neovim/neovim/blob/master/INSTALL.md), then run this script again."
fi
say "Neovim $(nvim_version) ($(command -v nvim))"

# tree-sitter CLI 0.26.1+ (nvim-treesitter builds the parsers with it).
if [[ -z "$(tree_sitter_version)" ]]; then
  need tree-sitter tree-sitter-cli - tree-sitter-cli tree-sitter tree-sitter-cli dev-util/tree-sitter-cli tree-sitter-cli
fi
v="$(tree_sitter_version)"
if [[ -z "$v" ]] || ! version_ge "$v" "$TREE_SITTER_MIN"; then
  if [[ -n "$v" ]]; then say "tree-sitter $v is older than $TREE_SITTER_MIN."; fi
  install_tree_sitter_release || warn "Install tree-sitter CLI $TREE_SITTER_MIN or newer yourself (https://github.com/tree-sitter/tree-sitter/releases or cargo install tree-sitter-cli); treesitter parsers need it."
fi
if [[ -n "$(tree_sitter_version)" ]]; then say "tree-sitter $(tree_sitter_version) ($(command -v tree-sitter))"; fi

install_font || warn "Could not install the Nerd Font; install one from https://www.nerdfonts.com yourself."

say
say "Dependencies installed."
if [[ -e "$LOCAL_BIN/nvim" || -e "$LOCAL_BIN/tree-sitter" || -e "$LOCAL_BIN/fd" ]]; then
  say "Some tools were put in $LOCAL_BIN. Make sure it is on your PATH, for example:"
  say "  echo 'export PATH=\"$LOCAL_BIN:\$PATH\"' >> ~/.bashrc   # or ~/.zshrc"
fi
say "Next: open nvim, wait for the plugins to install, run :CodeArtSetup, then :checkhealth codeart."
say "Your settings, plugins and key maps go in the user/ folder of the config (:CodeArtConfig opens user/settings.lua)."
