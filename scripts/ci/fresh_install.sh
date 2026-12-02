#!/usr/bin/env bash
# Fresh install the way a new user does it (docs/installation.md), for
# .github/workflows/install.yml and for trying it in a container:
#
#   1. git clone CodeArt into the Neovim config folder
#   2. run the installer (Linux/macOS; Windows runs installer/windows.ps1 first)
#   3. install the plugins headless (:Lazy restore, the versions in lazy-lock.json)
#   4. :CodeArtLanguages install for a couple of packs, then
#      :checkhealth codeart must have no ERROR (scripts/ci/install_check.lua)
#   5. the startup smoke test (scripts/ci/smoke.lua)
#   6. the clone must still be clean (no tracked file changed by the install)
#
# Usage: scripts/ci/fresh_install.sh SOURCE
#   SOURCE  what to clone: a path to a CodeArt checkout or a git URL
# Environment:
#   CODEART_CONFIG_DIR     clone target (default: ${XDG_CONFIG_HOME:-~/.config}/nvim)
#   CODEART_RUN_INSTALLER  1 (default) runs installer/linux-mac.sh; 0 skips it
#   CODEART_LANGUAGES      packs to install (default: "lua python")
#   CODEART_REF            commit to check out after cloning (default: SOURCE's HEAD)

set -euo pipefail

src="${1:?usage: fresh_install.sh SOURCE}"
config="${CODEART_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/nvim}"
languages="${CODEART_LANGUAGES:-lua python}"

step() { printf '\n==> %s\n' "$*"; }

# A checkout owned by another user (CI containers) is "dubious" to git.
if [[ -n "${CI:-}" ]]; then
  git config --global --add safe.directory '*'
fi

step "git clone $src $config"
if [[ -e "$config" ]]; then
  echo "$config already exists; remove it first." >&2
  exit 1
fi
mkdir -p "$(dirname "$config")"
git clone --quiet "$src" "$config"
if [[ -n "${CODEART_REF:-}" ]]; then
  git -C "$config" checkout --quiet "$CODEART_REF"
fi
git -C "$config" log --oneline -1

if [[ "${CODEART_RUN_INSTALLER:-1}" == "1" ]]; then
  step "installer/linux-mac.sh"
  CODEART_SKIP_FONT="${CODEART_SKIP_FONT:-1}" bash "$config/installer/linux-mac.sh"
  # The installer may put nvim, tree-sitter and fd in ~/.local/bin.
  export PATH="$HOME/.local/bin:$PATH"
fi

step "tools"
nvim --version | sed -n 1p
for tool in git gcc cc rg fd tree-sitter node npm python3 python; do
  if command -v "$tool" >/dev/null 2>&1; then
    printf '  %-12s %s\n' "$tool" "$(command -v "$tool")"
  else
    printf '  %-12s (not found)\n' "$tool"
  fi
done

step "user/settings.lua: languages = { $languages }"
list=""
for l in $languages; do list="$list\"$l\", "; done
mkdir -p "$config/user"
printf 'return { languages = { %s} }\n' "$list" >"$config/user/settings.lua"
cat "$config/user/settings.lua"

step "install plugins (:Lazy restore)"
# lazy.nvim records whatever it ended up with in lazy-lock.json, so a network
# hiccup during a checkout shows up as a changed lockfile: try again.
for attempt in 1 2 3; do
  nvim --headless -c "Lazy! restore" -c qa
  if git -C "$config" diff --quiet -- lazy-lock.json; then
    break
  fi
  echo "lazy-lock.json changed (a plugin is not at its pinned commit); attempt $attempt, retrying"
  git -C "$config" diff -- lazy-lock.json
  git -C "$config" checkout -- lazy-lock.json
done

cd "$config"
step ":CodeArtLanguages install and :checkhealth codeart"
nvim --headless --cmd "luafile scripts/ci/install_check.lua"

step "startup smoke test"
nvim --headless --cmd "luafile scripts/ci/smoke.lua"

# A fresh install must leave the clone clean, or :CodeArtUpdate stops on it.
step "git status (must be clean)"
dirty="$(git -C "$config" status --porcelain)"
if [[ -n "$dirty" ]]; then
  echo "The install changed tracked files:" >&2
  echo "$dirty" >&2
  git -C "$config" diff >&2
  exit 1
fi

step "fresh install OK"
