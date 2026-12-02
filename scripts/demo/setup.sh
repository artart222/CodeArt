#!/usr/bin/env bash
# Build an isolated CodeArt sandbox for recording the README demo GIF and
# screenshots.
#
# Usage (from the repo root):
#   ./scripts/demo/setup.sh
#   vhs scripts/demo/demo.tape      # writes docs/assets/demo.gif
#   vhs scripts/demo/screenshots.tape && ./scripts/demo/optimize.sh
#
# Everything lives under /tmp/codeart-demo (config, data, state, cache and a
# tiny Lua project). Your own Neovim config and data are never touched: the
# sandbox sets its own XDG_* directories and gets a copy of this checkout.
#
# Needs: nvim 0.12+, git, rsync, tree-sitter CLI, and network access (plugins,
# lua-language-server via Mason, treesitter parsers).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DEMO_DIR="/tmp/codeart-demo" # demo.tape sources $DEMO_DIR/env.sh

mkdir -p "$DEMO_DIR"/{config/nvim,data,state,cache}

# A copy of this checkout, without git metadata or a personal settings file,
# so the recording shows the defaults.
rsync -a --delete --exclude .git --exclude codeart_settings.lua --exclude /user/ "$ROOT/" "$DEMO_DIR/config/nvim/"

cat >"$DEMO_DIR/env.sh" <<ENV
export XDG_CONFIG_HOME="$DEMO_DIR/config"
export XDG_DATA_HOME="$DEMO_DIR/data"
export XDG_STATE_HOME="$DEMO_DIR/state"
export XDG_CACHE_HOME="$DEMO_DIR/cache"
unset NVIM_APPNAME
ENV
# shellcheck disable=SC1091
source "$DEMO_DIR/env.sh"

# Plugins at the versions pinned in lazy-lock.json.
nvim --headless -c "Lazy! restore" -c qa

# lua-language-server (inside the sandbox's Mason) for completion and signatures.
nvim --headless \
  -c "lua require('lazy').load({ plugins = { 'mason.nvim' } })" \
  -c "MasonInstall lua-language-server" \
  -c "lua vim.wait(300000, function() return vim.fn.executable(vim.fn.stdpath('data') .. '/mason/bin/lua-language-server') == 1 end, 1000)" \
  -c qa

# Treesitter parser for highlighting.
nvim --headless \
  -c "lua require('lazy').load({ plugins = { 'nvim-treesitter' } }); require('nvim-treesitter').install({ 'lua' }):wait(240000)" \
  -c qa

# A tiny Lua project to edit in the demo.
PROJECT="$DEMO_DIR/project"
rm -rf "$PROJECT"
mkdir -p "$PROJECT/src"
cat >"$PROJECT/.luarc.json" <<'JSON'
{
  "runtime.version": "LuaJIT",
  "runtime.path": ["?.lua", "?/init.lua", "src/?.lua"],
  "workspace.checkThirdParty": false
}
JSON
cat >"$PROJECT/src/greet.lua" <<'LUA'
local M = {}

--- Build a greeting for someone.
---@param name string Who to greet
---@param excited boolean Add an exclamation mark
---@return string
function M.greet(name, excited)
  local text = "Hello, " .. name
  if excited then
    text = text .. "!"
  end
  return text
end

return M
LUA
cat >"$PROJECT/src/util.lua" <<'LUA'
local M = {}

--- Clamp a number between two bounds.
---@param value number
---@param min number
---@param max number
---@return number
function M.clamp(value, min, max)
  return math.max(min, math.min(max, value))
end

return M
LUA
cat >"$PROJECT/main.lua" <<'LUA'
local greet = require("greet")
local util = require("util")

print(util.clamp(42, 0, 10))
LUA
printf '# demo\n\nA tiny Lua project for the CodeArt demo.\n' >"$PROJECT/README.md"
git -C "$PROJECT" init -q
git -C "$PROJECT" add -A
git -C "$PROJECT" -c user.name=demo -c user.email=demo@example.com commit -qm "demo project"

# Warm-up run: blink.cmp downloads its prebuilt fuzzy matcher on first use,
# which would otherwise show a "Downloading" notice in the recording.
(cd "$PROJECT" && nvim --headless main.lua \
  -c "lua require('lazy').load({ plugins = { 'blink.cmp' } })" \
  -c "lua vim.wait(120000, function() return #vim.fn.glob(vim.fn.stdpath('data') .. '/lazy/blink.cmp/target/release/*blink_cmp_fuzzy*', false, true) > 0 end, 500)" \
  -c "lua vim.wait(3000)" \
  -c qa)

echo
echo "Sandbox ready in $DEMO_DIR. Record with: vhs scripts/demo/demo.tape (GIF) or vhs scripts/demo/screenshots.tape (screenshots)"
