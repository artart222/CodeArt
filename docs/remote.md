# Remote and containers

CodeArt has no remote-editing plugin. Neovim 0.12 can already run on one machine and show its screen on another, and that is what this page uses. In every setup below, CodeArt, its plugins, the language servers, Mason, formatters, run tasks and git all run **on the remote machine**; your local terminal only draws the screen and sends keys.

## Install CodeArt on the remote

Install CodeArt on the server the normal way ([Installation](installation.md)), then copy your `user/` folder so you get your own settings, plugins and key maps there too:

```bash
rsync -a ~/.config/nvim/user/ server:.config/nvim/user/
```

Start `nvim` on the server once (or run `:CodeArtLanguages install`) so the tools for your language packs install there. `:CodeArtUpdate` on the server updates the server's copy.

## Plain SSH

The simplest way: log in and run Neovim in the SSH terminal.

```bash
ssh -t server nvim
```

This works everywhere, Windows included. If the connection drops, the session is gone (unsaved changes are kept in swap files). Run it inside `tmux` on the server if you want it to survive.

## A server that keeps running

Neovim 0.12 can run without a screen (`nvim --headless --listen`), and a local Neovim can attach to it (`nvim --remote-ui`), switch to it (`:connect`) and leave it running (`:detach`). Over SSH, forward the server's socket to your machine:

```bash
# 1. on the server: start CodeArt in the background, listening on a socket
ssh server 'mkdir -p -m 700 ~/.cache/nvim && nohup nvim --headless --listen ~/.cache/nvim/codeart.sock >/dev/null 2>&1 &'

# 2. on your machine: forward the socket (the remote path must be absolute)
ssh -f -N -L /tmp/codeart-server.sock:/home/you/.cache/nvim/codeart.sock server

# 3. attach
nvim --remote-ui --server /tmp/codeart-server.sock
```

Inside the attached Neovim:

| Command | What it does |
|---------|--------------|
| `:detach` | Closes your screen; the server keeps running with your buffers, windows, terminals and running tasks. Run step 3 again to come back, even after the SSH connection dropped (redo step 2 first) |
| `:connect /tmp/codeart-server.sock` | From a Neovim you already have open, switch this screen to the server |
| `:connect! /tmp/codeart-server.sock` | The same, and stop the Neovim you came from if nothing else is attached to it |
| `:qa` | Quits the server itself |

A small helper for your shell config that does all three steps:

```bash
nvim-ssh() {
  local host=$1 sock="/tmp/nvim-$1.sock" remote_home
  remote_home=$(ssh "$host" 'echo $HOME') || return
  ssh "$host" 'mkdir -p -m 700 ~/.cache/nvim; [ -S ~/.cache/nvim/codeart.sock ] ||
    (nohup nvim --headless --listen ~/.cache/nvim/codeart.sock >/dev/null 2>&1 &); sleep 1'
  rm -f "$sock"
  ssh -f -N -o ExitOnForwardFailure=yes -L "$sock:$remote_home/.cache/nvim/codeart.sock" "$host" &&
    nvim --remote-ui --server "$sock"
}
```

Things to know:

- **Keep it a socket.** A socket in a `700` folder can only be used by your user on the server. `--listen` also takes a TCP address, but a TCP port has no password: any user on the server could connect to it and run commands as you.
- **`nvim` not found?** `ssh server 'command'` does not read your interactive shell config, so a Neovim installed by Homebrew or in `~/.local/bin` may be missing from `PATH`. Use the full path, for example `/opt/homebrew/bin/nvim` or `~/.local/bin/nvim`.
- **Clipboard.** Yanks go to the server's clipboard, not yours. To copy to your local clipboard, try `vim.g.clipboard = "osc52"` in `user/` (your terminal must support OSC 52). The remote check below does not cover the clipboard.
- **Messages.** If the server has a message waiting when you attach, you see "Press ENTER"; press Enter.

The [CI workflow](https://github.com/artart222/CodeArt/actions/workflows/ci.yml) runs this recipe on every change: `scripts/ci/remote_check.sh` starts a throwaway `sshd` on 127.0.0.1, a CodeArt server behind it, forwards the socket, attaches a terminal with `:connect` and with `--remote-ui`, and checks that `:detach` leaves the server running. You can run it yourself with `scripts/ci/remote_check.sh user@server`.

## Windows

- **Windows as your machine:** plain SSH works. The server recipe works from WSL (it is Linux). From PowerShell, `nvim --remote-ui` works, but the Windows OpenSSH client may refuse to forward a Unix socket (`ssh -L /tmp/...`). Then your options are WSL, or a TCP port bound to 127.0.0.1 on a server **nobody else uses**: `nvim --headless --listen 127.0.0.1:6666` on the server, `ssh -N -L 6666:127.0.0.1:6666 server`, and `nvim --remote-ui --server 127.0.0.1:6666` locally.
- **Windows as the server:** not covered; use WSL on that machine, or plain SSH into a Windows OpenSSH server.

## Dev containers

A [dev container](https://containers.dev/) is a remote machine that happens to run in Docker, so the same rule applies: install CodeArt inside it. The [example](https://github.com/artart222/CodeArt/tree/main/docs/examples/devcontainer) has a `devcontainer.json` and a `codeart.sh` that installs Neovim 0.12, CodeArt's requirements and CodeArt, copies your `user/` folder in (bind-mounted read-only) and installs the plugins. Copy both files to `.devcontainer/` in your project and use the [Dev Container CLI](https://github.com/devcontainers/cli):

```bash
devcontainer up --workspace-folder .
devcontainer exec --workspace-folder . nvim
```

`codeart.sh` was tested in `mcr.microsoft.com/devcontainers/base:ubuntu-24.04`; it supports Debian and Ubuntu images on x86_64 and arm64. For a long-lived session in the container, start a server inside it (`nvim --headless --listen /tmp/codeart.sock`) and attach with `devcontainer exec --workspace-folder . nvim --remote-ui --server /tmp/codeart.sock`.
