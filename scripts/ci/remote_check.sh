#!/usr/bin/env bash
# Remote editing check: the recipe in docs/remote.md, end to end, with no
# plugin. A CodeArt server is the command of an SSH session (`nvim --headless
# --listen`, no nohup), its socket is forwarded with a second `ssh -L`, and
# the local side attaches with Neovim 0.12's built-in `nvim --remote-ui` and
# `:connect`. The server must exit when the last UI disconnects
# (`CODEART_REMOTE`) and when the SSH session ends.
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
server_ssh=
forward_ssh=
rsock=
rdir=
cleanup() {
  [ -S "${tmp:-}/local.sock" ] && nvim --server "$tmp/local.sock" --remote-send '<C-\><C-N>:qa!<CR>' >/dev/null 2>&1 || true
  for p in "${forward_ssh:-}" "${server_ssh:-}" "${pids[@]:-}"; do
    [ -n "$p" ] && kill "$p" 2>/dev/null || true
  done
  if [ -n "${rsock:-}" ]; then
    remote "pkill -f '$rsock' 2>/dev/null; rm -rf '${rdir}'" 2>/dev/null || true
  fi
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

# A hit-enter prompt on the server holds RPC requests until a key is pressed,
# so never wait on one forever.
limit=()
command -v timeout >/dev/null && limit=(timeout 20)
rexpr() { "${limit[@]}" nvim --server "$tmp/local.sock" --remote-expr "$1"; }
uis() { rexpr 'len(nvim_list_uis())'; }

server_running() {
  rexpr 'exists(":CodeArtUpdate")' >/dev/null 2>&1
}

remote_nvim_running() {
  # Match the nvim process, not the ssh command line that started it.
  [ -n "$rsock" ] && remote "ps -ax -o comm=,args= | grep -q '^nvim .*--listen $rsock'"
}

# Start the server as the command of an SSH session with a tty (ssh -tt),
# no nohup: a dropped client hangs up the pty and stops nvim.
# CODEART_REMOTE makes the server quit when the last UI leaves.
# Sets server_ssh, forward_ssh, rsock, rdir.
start_server() {
  rdir=$(remote 'd=$(mktemp -d "${TMPDIR:-/tmp}/codeart-remote.XXXXXX") && chmod 700 "$d" && echo "$d"')
  rsock="$rdir/nvim.sock"
  rm -f "$tmp/local.sock"
  ssh -tt "${ssh_opts[@]}" "$host" \
    "cd ~ && ${REMOTE_ENV:-} CODEART_REMOTE=1 ${REMOTE_NVIM:-nvim} --headless --listen '$rsock' ${REMOTE_FILE:+"'$REMOTE_FILE'"}" \
    >"$tmp/server.out" 2>&1 &
  server_ssh=$!
  for _ in $(seq 100); do remote "test -S '$rsock'" && break; sleep 0.2; done
  remote "test -S '$rsock'" || fail "remote server did not start: log=$(cat "$tmp/server.out" 2>/dev/null)"
  ssh "${ssh_opts[@]}" -N -L "$tmp/local.sock:$rsock" "$host" &
  forward_ssh=$!
  for _ in $(seq 50); do [ -S "$tmp/local.sock" ] && break; sleep 0.1; done
  [ -S "$tmp/local.sock" ] || fail "ssh -L did not create $tmp/local.sock"
  for _ in $(seq 100); do [ "$(rexpr 'luaeval("package.loaded[\"lazy\"] ~= nil and 1 or 0")' 2>/dev/null)" = 1 ] && break; sleep 0.2; done
  [ "$(rexpr 'luaeval("package.loaded[\"lazy\"] ~= nil and 1 or 0")')" = 1 ] || fail "lazy.nvim is not loaded on the server"
  [ "$(rexpr 'exists(":CodeArtUpdate")')" = 2 ] || fail ":CodeArtUpdate is missing on the server"
}

# The server is gone: RPC fails and the remote nvim process has exited.
wait_server_stopped() {
  local why=$1
  for _ in $(seq 50); do
    if ! server_running && ! remote_nvim_running; then
      wait "$server_ssh" 2>/dev/null || true
      server_ssh=
      if [ -n "${forward_ssh:-}" ]; then
        kill "$forward_ssh" 2>/dev/null || true
        wait "$forward_ssh" 2>/dev/null || true
        forward_ssh=
      fi
      rm -f "$tmp/local.sock"
      ok "$why"
      return 0
    fi
    sleep 0.2
  done
  fail "$why: the server is still running"
}

pty() {
  python3 - "$@" <<'PY'
import os, pty, sys, time, select, fcntl, struct, termios
cmd, keys, wait = sys.argv[1], sys.argv[2], float(sys.argv[3])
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

# --- 1. Closing the last UI stops the server (:connect, then the client dies)
start_server
ok "CodeArt server listening on the remote at $rsock"
ok "server runs CodeArt ($(rexpr 'luaeval("#vim.tbl_filter(function(p) return p._.loaded end, require(\"lazy\").plugins())")') plugins loaded)"
[ "$(uis)" = 0 ] || fail "server already has a UI"
pty "nvim --clean" ":connect! $tmp/local.sock\\r|\\r" 2 >/dev/null 2>&1 &
ptypid=$!
for _ in $(seq 40); do [ "$(uis)" = 1 ] && break; sleep 0.2; done
[ "$(uis)" = 1 ] || fail ":connect did not attach a UI to the remote server"
ok ":connect attached the local TUI to the remote server"
wait "$ptypid" || true
wait_server_stopped "closing the :connect UI stopped the server"

# --- 2. :detach stops the server
start_server
ok "server restarted for :detach"
pty "nvim --remote-ui --server $tmp/local.sock" "|\\r|||:detach\\r" 2 >/dev/null 2>&1 &
ptypid=$!
for _ in $(seq 40); do [ "$(uis)" = 1 ] && break; sleep 0.2; done
[ "$(uis)" = 1 ] || fail "nvim --remote-ui did not attach"
ok "nvim --remote-ui attached"
wait "$ptypid" || true
wait_server_stopped ":detach stopped the server"

# --- 3. Ending the SSH session stops the server (no nohup)
start_server
ok "server restarted to drop the SSH session"
kill "$server_ssh" 2>/dev/null || true
wait_server_stopped "ending the SSH session stopped the server"
if remote_nvim_running; then
  fail "remote nvim is still running after the SSH session ended"
fi
ok "no leftover nvim on the remote"

echo "remote check passed"
