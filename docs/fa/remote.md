# راه دور و کانتینرها

CodeArt افزونه‌ای برای ویرایش از راه دور ندارد. Neovim 0.12 خودش می‌تواند روی یک ماشین اجرا شود و صفحه‌اش را روی ماشین دیگری نشان دهد، و این صفحه از همین استفاده می‌کند. در همهٔ روش‌های زیر، CodeArt، افزونه‌ها، سرورهای زبان، Mason، قالب‌بندها، کارهای اجرا و git همه **روی ماشین راه دور** اجرا می‌شوند؛ ترمینال محلی شما فقط صفحه را می‌کشد و کلیدها را می‌فرستد.

## نصب CodeArt روی ماشین راه دور {#install-codeart-on-the-remote}

CodeArt را به روش معمول روی سرور نصب کنید ([نصب](installation.md))، بعد پوشهٔ `user/` خود را کپی کنید تا تنظیمات، افزونه‌ها و کلیدهای خودتان آنجا هم باشند:

```bash
rsync -a ~/.config/nvim/user/ server:.config/nvim/user/
```

یک بار `nvim` را روی سرور باز کنید (یا `:CodeArtLanguages install` را اجرا کنید) تا ابزارهای بسته‌های زبان آنجا نصب شوند. `:CodeArtUpdate` روی سرور، نسخهٔ سرور را به‌روز می‌کند.

## SSH ساده {#plain-ssh}

ساده‌ترین راه: وارد شوید و Neovim را در ترمینال SSH اجرا کنید.

```bash
ssh -t server nvim
```

این همه‌جا کار می‌کند، ویندوز هم. اگر اتصال قطع شود، نشست از بین می‌رود (تغییرات ذخیره‌نشده در فایل‌های swap می‌مانند). اگر می‌خواهید بماند، آن را داخل `tmux` روی سرور اجرا کنید.

## سروری که روشن می‌ماند {#a-server-that-keeps-running}

Neovim 0.12 می‌تواند بدون صفحه اجرا شود (`nvim --headless --listen`) و یک Neovim محلی می‌تواند به آن وصل شود (`nvim --remote-ui`)، به آن جابه‌جا شود (`:connect`) و آن را روشن رها کند (`:detach`). روی SSH، سوکت سرور را به ماشین خود فوروارد کنید:

```bash
# 1. روی سرور: CodeArt را در پس‌زمینه اجرا کنید تا روی یک سوکت گوش دهد
ssh server 'mkdir -p -m 700 ~/.cache/nvim && nohup nvim --headless --listen ~/.cache/nvim/codeart.sock >/dev/null 2>&1 &'

# 2. روی ماشین خودتان: سوکت را فوروارد کنید (مسیر راه دور باید کامل باشد)
ssh -f -N -L /tmp/codeart-server.sock:/home/you/.cache/nvim/codeart.sock server

# 3. وصل شوید
nvim --remote-ui --server /tmp/codeart-server.sock
```

داخل Neovim وصل‌شده:

| دستور | کارش |
|-------|------|
| `:detach` | صفحهٔ شما را می‌بندد؛ سرور با بافرها، پنجره‌ها، ترمینال‌ها و کارهای در حال اجرا روشن می‌ماند. برای برگشت مرحلهٔ 3 را دوباره اجرا کنید، حتی بعد از قطع اتصال SSH (اول مرحلهٔ 2 را تکرار کنید) |
| `:connect /tmp/codeart-server.sock` | از Neovimی که از قبل باز است، همین صفحه را به سرور ببرید |
| `:connect! /tmp/codeart-server.sock` | همان، و Neovimی که از آن آمده‌اید را اگر صفحهٔ دیگری به آن وصل نیست متوقف می‌کند |
| `:qa` | خود سرور را می‌بندد |

یک تابع کوچک برای پیکربندی شل که هر سه مرحله را انجام می‌دهد:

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

نکته‌ها:

- **سوکت بماند.** سوکتی در پوشه‌ای با دسترسی `700` فقط برای کاربر شما روی سرور قابل استفاده است. `--listen` آدرس TCP هم می‌گیرد، اما پورت TCP رمز ندارد: هر کاربری روی سرور می‌تواند به آن وصل شود و به‌جای شما دستور اجرا کند.
- **`nvim` پیدا نمی‌شود؟** `ssh server 'command'` پیکربندی شل تعاملی شما را نمی‌خواند، پس Neovimی که با Homebrew یا در `~/.local/bin` نصب شده ممکن است در `PATH` نباشد. مسیر کامل را بدهید، مثلاً `/opt/homebrew/bin/nvim` یا `~/.local/bin/nvim`.
- **کلیپ‌بورد.** کپی‌ها به کلیپ‌بورد سرور می‌روند، نه شما. برای کپی در کلیپ‌بورد محلی، `vim.g.clipboard = "osc52"` را در `user/` امتحان کنید (ترمینال شما باید OSC 52 را پشتیبانی کند). بررسی راه دور زیر کلیپ‌بورد را پوشش نمی‌دهد.
- **پیام‌ها.** اگر هنگام وصل شدن پیامی روی سرور منتظر باشد، «Press ENTER» را می‌بینید؛ Enter بزنید.

[گردش‌کار CI](https://github.com/artart222/CodeArt/actions/workflows/ci.yml) این روش را با هر تغییر اجرا می‌کند: `scripts/ci/remote_check.sh` یک `sshd` موقت روی 127.0.0.1 و یک سرور CodeArt پشت آن راه می‌اندازد، سوکت را فوروارد می‌کند، یک ترمینال را با `:connect` و با `--remote-ui` وصل می‌کند و بررسی می‌کند که `:detach` سرور را روشن نگه دارد. خودتان هم می‌توانید آن را با `scripts/ci/remote_check.sh user@server` اجرا کنید.

## ویندوز {#windows}

- **ویندوز به‌عنوان ماشین شما:** SSH ساده کار می‌کند. روش سرور از داخل WSL کار می‌کند (چون لینوکس است). از PowerShell، `nvim --remote-ui` کار می‌کند، اما کلاینت OpenSSH ویندوز ممکن است فوروارد سوکت یونیکس (`ssh -L /tmp/...`) را قبول نکند. آن وقت گزینه‌ها WSL است، یا پورت TCPی که روی 127.0.0.1 سروری بسته شده که **کس دیگری از آن استفاده نمی‌کند**: روی سرور `nvim --headless --listen 127.0.0.1:6666`، بعد `ssh -N -L 6666:127.0.0.1:6666 server` و در ماشین خودتان `nvim --remote-ui --server 127.0.0.1:6666`.
- **ویندوز به‌عنوان سرور:** پوشش داده نمی‌شود؛ روی آن ماشین از WSL استفاده کنید، یا با SSH ساده به سرور OpenSSH ویندوز وصل شوید.

## کانتینرهای توسعه {#dev-containers}

[کانتینر توسعه](https://containers.dev/) یک ماشین راه دور است که در Docker اجرا می‌شود، پس همان قاعده برقرار است: CodeArt را داخل آن نصب کنید. [نمونه](https://github.com/artart222/CodeArt/tree/main/docs/examples/devcontainer) یک `devcontainer.json` و یک `codeart.sh` دارد که Neovim 0.12، پیش‌نیازهای CodeArt و خود CodeArt را نصب می‌کند، پوشهٔ `user/` شما را (که فقط‌خواندنی mount شده) کپی می‌کند و افزونه‌ها را نصب می‌کند. هر دو فایل را در `.devcontainer/` پروژهٔ خود کپی کنید و از [Dev Container CLI](https://github.com/devcontainers/cli) استفاده کنید:

```bash
devcontainer up --workspace-folder .
devcontainer exec --workspace-folder . nvim
```

`codeart.sh` در `mcr.microsoft.com/devcontainers/base:ubuntu-24.04` آزمایش شده است و ایمیج‌های دبیان و اوبونتو را روی x86_64 و arm64 پشتیبانی می‌کند. برای نشستی که در کانتینر بماند، یک سرور داخل آن اجرا کنید (`nvim --headless --listen /tmp/codeart.sock`) و با `devcontainer exec --workspace-folder . nvim --remote-ui --server /tmp/codeart.sock` به آن وصل شوید.
