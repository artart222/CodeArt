#!/usr/bin/env bash
# Remote editing check: the recipe in docs/remote.md, end to end, with no
# plugin. A CodeArt server runs on the "remote" host (`nvim --headless
# --listen`), its socket is forwarded over SSH (`ssh -L`), and the local side
# attaches with Neovim 0.12's built-in `nvim --remote-ui` and `:connect`, then
# `:detach`es and reattaches while the server keeps running.
#
#   scripts/ci/remote_check.sh [user@host]
#
# Without a host it starts a throwaway sshd on 127.0.0.1 (its own host key,
# client key and authorized_keys in a temp folder; nothing in ~/.ssh is read
# or changed) and uses that as the remote, so it runs the same in CI and on a
# laptop. The remote needs CodeArt with its plugins installed; locally only
# nvim 0.12+, ssh and python3 (for a pseudo-terminal) are needed.
#
# Environment:
#   REMOTE_ENV   extra `VAR=value ...` for the remote nvim (for example XDG_*
#                folders when CodeArt is not in ~/.config/nvim)
#   REMOTE_NVIM  nvim on the remote (default: nvim). A non-interactive SSH
#                shell may not have it on PATH, e.g. Homebrew's
#                /opt/homebrew/bin/nvim
#   REMOTE_FILE  file the server opens (default: lua/codeart/options.lua of the
#                remote config, which also starts the Lua language server
#                when the lua pack is on)
# Remote commands are built locally on purpose and run in the remote shell:
# shellcheck disable=SC2029,SC2016
set -euo pipefail

tmp=$(mktemp -d "${TMPDIR:-/tmp}/codeart-remote.XXXXXX")
pids=()
rsock=
cleanup() {
  [ -S "$tmp/local.sock" ] && nvim --server "$tmp/local.sock" --remote-send '<C-\><C-N>:qa!<CR>' >/dev/null 2>&1 || true
  if [ -n "$rsock" ]; then
    sleep 0.5
    remote "pkill -f '$rsock' 2>/dev/null; rm -rf '${rsock%/*}'" || true
  fi
  for p in "${pids[@]:-}"; do [ -n "$p" ] && kill "$p" 2>/dev/null || true; done
  rm -rf "$tmp"
}
trap cleanup EXIT

fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "ok: $*"; }

host=${1:-}
ssh_opts=(-o BatchMode=yes -o ExitOnForwardFailure=yes)
if [ -z "$host" ]; then
  sshd=$(command -v sshd || echo /usr/sbin/sshd)
  [ -x "$sshd" ] || fail "no host given and no sshd to start"
  port=$((20000 + RANDOM % 20000))
  ssh-keygen -q -t ed25519 -N '' -f "$tmp/host_key"
  ssh-keygen -q -t ed25519 -N '' -f "$tmp/client_key"
  cp "$tmp/client_key.pub" "$tmp/authorized_keys"
  chmod 600 "$tmp/authorized_keys"
  cat >"$tmp/sshd_config" <<CONF
Port $port
ListenAddress 127.0.0.1
HostKey $tmp/host_key
PidFile $tmp/sshd.pid
AuthorizedKeysFile $tmp/authorized_keys
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
StrictModes no
UsePAM no
AllowStreamLocalForwarding yes
CONF
  "$sshd" -D -e -f "$tmp/sshd_config" 2>"$tmp/sshd.log" &
  pids+=($!)
  for _ in $(seq 50); do nc -z 127.0.0.1 "$port" 2>/dev/null && break; sleep 0.1; done
  host="$(id -un)@127.0.0.1"
  ssh_opts+=(-p "$port" -i "$tmp/client_key" -o IdentitiesOnly=yes
    -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR)
  ok "throwaway sshd on 127.0.0.1:$port"
fi

remote() { ssh "${ssh_opts[@]}" "$host" "$@"; }

# 1. Start the CodeArt server on the remote, listening on a socket in a
#    private folder (a socket is reachable only by its owner; a TCP port is
#    open to every user of the remote host).
rdir=$(remote 'd=$(mktemp -d "${TMPDIR:-/tmp}/codeart-remote.XXXXXX") && chmod 700 "$d" && echo "$d"')
rsock="$rdir/nvim.sock"
remote "cd ~ && ${REMOTE_ENV:-} nohup ${REMOTE_NVIM:-nvim} --headless --listen '$rsock' ${REMOTE_FILE:+"'$REMOTE_FILE'"} >'$rdir/nvim.log' 2>&1 </dev/null &"
for _ in $(seq 100); do remote "test -S '$rsock'" && break; sleep 0.2; done
remote "test -S '$rsock'" || fail "remote server did not start: $(remote "cat '$rdir/nvim.log'")"
ok "CodeArt server listening on the remote at $rsock"

# 2. Forward the socket.
ssh "${ssh_opts[@]}" -N -L "$tmp/local.sock:$rsock" "$host" &
pids+=($!)
for _ in $(seq 50); do [ -S "$tmp/local.sock" ] && break; sleep 0.1; done
[ -S "$tmp/local.sock" ] || fail "ssh -L did not create $tmp/local.sock"
ok "socket forwarded to $tmp/local.sock"

# A hit-enter prompt on the server holds RPC requests until a key is pressed,
# so never wait on one forever.
limit=()
command -v timeout >/dev/null && limit=(timeout 20)
rexpr() { "${limit[@]}" nvim --server "$tmp/local.sock" --remote-expr "$1"; }

# 3. It is CodeArt, and it finished starting.
for _ in $(seq 100); do [ "$(rexpr 'luaeval("package.loaded[\"lazy\"] ~= nil and 1 or 0")' 2>/dev/null)" = 1 ] && break; sleep 0.2; done
[ "$(rexpr 'luaeval("package.loaded[\"lazy\"] ~= nil and 1 or 0")')" = 1 ] || fail "lazy.nvim is not loaded on the server"
[ "$(rexpr 'exists(":CodeArtUpdate")')" = 2 ] || fail ":CodeArtUpdate is missing on the server"
ok "server runs CodeArt ($(rexpr 'luaeval("#vim.tbl_filter(function(p) return p._.loaded end, require(\"lazy\").plugins())")') plugins loaded)"

# 4. A local TUI attaches with :connect, detaches, and reattaches with
#    --remote-ui. A pseudo-terminal stands in for the user's terminal.
uis() { rexpr 'len(nvim_list_uis())'; }
pty() { # CMD KEYS WAIT: run CMD in a pty, type KEYS ("|" = pause 1 s), wait
  python3 - "$@" <<'PY'
import os, pty, sys, time, select
cmd, keys, wait = sys.argv[1], sys.argv[2], float(sys.argv[3])
import fcntl, struct, termios
pid, fd = pty.fork()
if pid == 0:
    fcntl.ioctl(0, termios.TIOCSWINSZ, struct.pack("HHHH", 40, 140, 0, 0))
    os.environ["TERM"] = "xterm-256color"
    os.execvp("sh", ["sh", "-c", cmd])
def drain(t):
    end = time.time() + t
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.05)
        if r:
            try:
                data = os.read(fd, 65536)
            except OSError:
                return
            # Answer terminal queries so the TUI does not stall.
            if b"\x1b[6n" in data: os.write(fd, b"\x1b[1;1R")
            if b"\x1b[c" in data: os.write(fd, b"\x1b[?62;22c")
drain(1.5)
for chunk in keys.split("|"):
    if chunk: os.write(fd, chunk.encode().decode("unicode_escape").encode())
    drain(1.0)
drain(wait)
try:
    os.kill(pid, 9)
except ProcessLookupError:
    pass
PY
}

[ "$(uis)" = 0 ] || fail "server already has a UI"
# :connect from a plain local nvim, then hold the UI for a few seconds while
# we count UIs on the server.
pty "nvim --clean" ":connect! $tmp/local.sock\\r|\\r" 5 >/dev/null 2>&1 &
ptypid=$!
for _ in $(seq 40); do [ "$(uis)" = 1 ] && break; sleep 0.2; done
[ "$(uis)" = 1 ] || fail ":connect did not attach a UI to the remote server"
ok ":connect attached the local TUI to the remote server"
wait "$ptypid" || true
for _ in $(seq 40); do [ "$(uis)" = 0 ] && break; sleep 0.2; done

# nvim --remote-ui, then :detach: the UI leaves and the server keeps running.
pty "nvim --remote-ui --server $tmp/local.sock" "|\\r|||:detach\\r" 2 >/dev/null 2>&1 &
ptypid=$!
for _ in $(seq 40); do [ "$(uis)" = 1 ] && break; sleep 0.2; done
[ "$(uis)" = 1 ] || fail "nvim --remote-ui did not attach"
ok "nvim --remote-ui attached"
wait "$ptypid" || true
for _ in $(seq 40); do [ "$(uis)" = 0 ] && break; sleep 0.2; done
[ "$(uis)" = 0 ] || fail ":detach did not leave the server without a UI"
[ "$(rexpr 'exists(":CodeArtUpdate")')" = 2 ] || fail "server stopped after :detach"
ok ":detach left the server running with no UI"

echo "remote check passed"
