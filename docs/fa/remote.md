# راه دور و کانتینرها

CodeArt افزونه‌ای برای ویرایش از راه دور ندارد. Neovim 0.12 خودش می‌تواند روی یک ماشین اجرا شود و صفحه‌اش را روی ماشین دیگری نشان دهد، و این صفحه از همین استفاده می‌کند. در همهٔ روش‌های زیر، CodeArt، افزونه‌ها، سرورهای زبان، Mason، قالب‌بندها، کارهای اجرا و git همه **روی ماشین راه دور** اجرا می‌شوند؛ ترمینال محلی شما فقط صفحه را می‌کشد و کلیدها را می‌فرستد. وقتی قطع اتصال می‌کنید، Neovim راه دور متوقف می‌شود.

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

## لینک‌های کند {#slow-links}

وقتی CodeArt در یک نشست راه دور اجرا می‌شود، به پیش‌فرض‌های کم‌تأخیر می‌رود. نشست وقتی راه دور حساب می‌شود که `SSH_TTY` یا `SSH_CONNECTION` تنظیم شده باشد (مثل `ssh -t server nvim` ساده، tmux که روی SSH باز شده، یا شل یک dev container) یا `CODEART_REMOTE` تنظیم شده باشد (روش وصل شدن در پایین). در این نشست CodeArt:

- مقدار `'ttimeoutlen'` را روی 10 میلی‌ثانیه می‌گذارد تا Esc و کد کلیدهایی مثل کلیدهای جهت تقریباً بلافاصله اثر کنند و منتظر `'timeoutlen'` نمانند. خود `'timeoutlen'` روی 200 میلی‌ثانیه می‌ماند، پس which-key هنوز فرصت نشان دادن راهنماهایش را دارد.
- اسکرول نرم snacks.nvim و انیمیشن‌هایش را خاموش می‌کند، حتی اگر آن را با `ui.smooth_scroll = true` روشن کرده باشید.
- better-escape.nvim را بار نمی‌کند، حتی اگر آن را با `editor.better_escape = true` روشن کرده باشید. ترکیب `jk` / `jj` آن منتظر کلید بعدی می‌ماند و روی لینک کند کند به نظر می‌رسد؛ به‌جایش Esc فوری عمل می‌کند.

بیرون از نشست‌های راه دور هیچ چیز تغییر نمی‌کند.

برای خاموش کردن همهٔ این‌ها، در `user/settings.lua` بنویسید:

```lua
return {
  schema_version = 3,
  editor = {
    remote_tuning = false,
  },
}
```

برای تغییر هر بخش به‌تنهایی، از یک جدول استفاده کنید. هر بخشی که ننویسید پیش‌فرض راه دور را نگه می‌دارد:

```lua
return {
  schema_version = 3,
  editor = {
    remote_tuning = {
      ttimeoutlen = false, -- 'ttimeoutlen' خودتان بماند (یا عددی به‌جای 10)
      smooth_scroll = true, -- اسکرول نرم در نشست راه دور بماند
      better_escape = true, -- ترکیب jk / jj در نشست راه دور بماند
    },
  },
}
```

`remote_tuning = { enabled = false }` همان کار `remote_tuning = false` را می‌کند.

روی اتصال کند، [`:connect ssh://[user@]host[:port]`](#neovim-013-connect) داخلی Neovim 0.13 را هم در نظر بگیرید. Neovim محلی خودتان صفحه را می‌کشد و کلیدها را خودش پردازش می‌کند، پس تایپ و اسکرول منتظر شبکه نمی‌مانند؛ سمت راه دور سرور را اجرا می‌کند.

## کشف خودکار SSH در Neovim 0.13+ {#neovim-013-connect}

Neovim 0.13 ابزارهای داخلی بیشتری روی روش سوکت زیر اضافه کرده است:

- **`:connect` (بدون آرگومان):** یک منوی `vim.ui.select()` باز می‌کند که سرورهای محلیِ پیداشده توسط `serverlist()` و میزبان‌های `~/.ssh/config` را بر اساس آخرین فعالیت نشان می‌دهد.
- **`:connect ssh://[user@]host[:port]`:** مستقیم روی SSH وصل می‌شود (`stdpath("config")` شما را همگام می‌کند و اگر `nvim` راه دور هم‌نسخه یا جدیدتر باشد از آن استفاده می‌کند؛ در غیر این صورت آن را نصب می‌کند).
- **`:detach!`:** رابط کاربری فعلی را بدون قطع شدن به‌صورت *قابل جدا شدن* علامت می‌زند. اگر ترمینال بسته شود یا SSH قطع شود، سرور در پس‌زمینه زنده می‌ماند و بعداً می‌توانید با `:connect` یا `--remote-ui` دوباره وصل شوید (مشابه tmux). قبل از جدا شدن می‌توانید آدرس سرور را با `:echo v:servername` ببینید.

روی Neovim 0.12 (یا وقتی فوروارد صریح سوکت را ترجیح می‌دهید)، از روش زیر استفاده کنید.

## وصل شدن روی SSH {#attach-over-ssh}

Neovim 0.12 می‌تواند بدون صفحه اجرا شود (`nvim --headless --listen`) و یک Neovim محلی می‌تواند به آن وصل شود (`nvim --remote-ui`) یا به آن جابه‌جا شود (`:connect`). روی SSH، سرور را به‌عنوان دستور نشست SSH با یک tty اجرا کنید (`ssh -t`، نه `nohup`، تا قطع اتصال آن را متوقف کند) و سوکتش را فوروارد کنید:

```bash
# 1. روی سرور، به‌عنوان دستور نشست SSH، با یک tty: CodeArt را روی یک سوکت
#    گوش دهید. بستن این نشست (یا قطع شدن اتصال) سرور را متوقف می‌کند.
#    از nohup استفاده نکنید.
ssh -t server 'mkdir -p -m 700 ~/.cache/nvim && CODEART_REMOTE=1 nvim --headless --listen ~/.cache/nvim/codeart.sock'

# 2. روی ماشین خودتان، بعد از بالا آمدن سرور: سوکت را فوروارد کنید
#    (مسیر راه دور باید کامل باشد)
ssh -N -L /tmp/codeart-server.sock:/home/you/.cache/nvim/codeart.sock server

# 3. وصل شوید
nvim --remote-ui --server /tmp/codeart-server.sock
```

`CODEART_REMOTE=1` باعث می‌شود سرور وقتی آخرین رابط کاربری قطع شود متوقف شود (`:detach`، بستن ترمینال، یا قطع شدن کلاینت). اول بافرهای قابل ذخیره نوشته می‌شوند؛ تغییراتی که نوشته نشوند دور ریخته می‌شوند (اگر نشست SSH قطع شود، ممکن است فایل‌های swap بمانند).

داخل Neovim وصل‌شده:

| دستور | کارش |
|-------|------|
| `:qa` | سرور را می‌بندد و قطع اتصال می‌کند |
| `:detach` | این صفحه را قطع می‌کند؛ چون آخرین رابط کاربری بود، سرور بعد از آن متوقف می‌شود |
| `:connect /tmp/codeart-server.sock` | از Neovimی که از قبل باز است، همین صفحه را به سرور ببرید |
| `:connect! /tmp/codeart-server.sock` | همان، و Neovimی که از آن آمده‌اید را اگر صفحهٔ دیگری به آن وصل نیست متوقف می‌کند |

یک تابع کوچک برای پیکربندی شل که سرور را اجرا می‌کند، سوکت را فوروارد می‌کند و وصل می‌شود؛ وقتی خارج شوید، سرور هم متوقف می‌شود:

```bash
nvim-ssh() {
  local host=$1 sock="/tmp/nvim-$1.sock" remote_home remote_sock
  remote_home=$(ssh "$host" 'echo $HOME') || return
  remote_sock="$remote_home/.cache/nvim/codeart.sock"
  ssh "$host" 'mkdir -p -m 700 ~/.cache/nvim' || return
  rm -f "$sock"
  ssh -tt "$host" "CODEART_REMOTE=1 nvim --headless --listen '$remote_sock'" &
  local server_ssh=$!
  for _ in $(seq 50); do ssh "$host" "test -S '$remote_sock'" && break; sleep 0.1; done
  ssh -f -N -o ExitOnForwardFailure=yes -L "$sock:$remote_sock" "$host" || { kill $server_ssh; return; }
  nvim --remote-ui --server "$sock"
  wait $server_ssh 2>/dev/null
}
```

نکته‌ها:

- **سوکت بماند.** سوکتی در پوشه‌ای با دسترسی `700` فقط برای کاربر شما روی سرور قابل استفاده است. `--listen` آدرس TCP هم می‌گیرد، اما پورت TCP رمز ندارد: هر کاربری روی سرور می‌تواند به آن وصل شود و به‌جای شما دستور اجرا کند.
- **`nvim` پیدا نمی‌شود؟** `ssh server 'command'` پیکربندی شل تعاملی شما را نمی‌خواند، پس Neovimی که با Homebrew یا در `~/.local/bin` نصب شده ممکن است در `PATH` نباشد. مسیر کامل را بدهید، مثلاً `/opt/homebrew/bin/nvim` یا `~/.local/bin/nvim`.
- **کلیپ‌بورد.** کپی‌ها به کلیپ‌بورد سرور می‌روند، نه شما. برای کپی در کلیپ‌بورد محلی، `vim.g.clipboard = "osc52"` را در `user/` امتحان کنید (ترمینال شما باید OSC 52 را پشتیبانی کند). بررسی راه دور زیر کلیپ‌بورد را پوشش نمی‌دهد.
- **پیام‌ها.** اگر هنگام وصل شدن پیامی روی سرور منتظر باشد، «Press ENTER» را می‌بینید؛ Enter بزنید.

[گردش‌کار CI](https://github.com/artart222/CodeArt/actions/workflows/ci.yml) این روش را با هر تغییر اجرا می‌کند: `scripts/ci/remote_check.sh` یک `sshd` موقت روی 127.0.0.1 و یک سرور CodeArt به‌عنوان دستور نشست SSH راه می‌اندازد، سوکت را فوروارد می‌کند، یک ترمینال را با `:connect` و با `--remote-ui` وصل می‌کند و بررسی می‌کند که بستن رابط کاربری، `:detach` و پایان نشست SSH همه سرور را متوقف کنند. خودتان هم می‌توانید آن را با `scripts/ci/remote_check.sh user@server` اجرا کنید.

## ویندوز {#windows}

- **ویندوز به‌عنوان ماشین شما:** SSH ساده کار می‌کند. روش وصل شدن از داخل WSL کار می‌کند (چون لینوکس است). از PowerShell، `nvim --remote-ui` کار می‌کند، اما کلاینت OpenSSH ویندوز ممکن است فوروارد سوکت یونیکس (`ssh -L /tmp/...`) را قبول نکند. آن وقت گزینه‌ها WSL است، یا پورت TCPی که روی 127.0.0.1 سروری بسته شده که **کس دیگری از آن استفاده نمی‌کند**: روی سرور `ssh -t server 'CODEART_REMOTE=1 nvim --headless --listen 127.0.0.1:6666'`، بعد `ssh -N -L 6666:127.0.0.1:6666 server` و در ماشین خودتان `nvim --remote-ui --server 127.0.0.1:6666`. سرور وقتی قطع اتصال کنید یا نشست SSH تمام شود همچنان متوقف می‌شود.
- **ویندوز به‌عنوان سرور:** پوشش داده نمی‌شود؛ روی آن ماشین از WSL استفاده کنید، یا با SSH ساده به سرور OpenSSH ویندوز وصل شوید.

## کانتینرهای توسعه {#dev-containers}

[کانتینر توسعه](https://containers.dev/) یک ماشین راه دور است که در Docker اجرا می‌شود، پس همان قاعده برقرار است: CodeArt را داخل آن نصب کنید. [نمونه](https://github.com/artart222/CodeArt/tree/main/docs/examples/devcontainer) یک `devcontainer.json` و یک `codeart.sh` دارد که Neovim 0.12، پیش‌نیازهای CodeArt و خود CodeArt را نصب می‌کند، پوشهٔ `user/` شما را (که فقط‌خواندنی mount شده) کپی می‌کند و افزونه‌ها را نصب می‌کند. هر دو فایل را در `.devcontainer/` پروژهٔ خود کپی کنید و از [Dev Container CLI](https://github.com/devcontainers/cli) استفاده کنید:

```bash
devcontainer up --workspace-folder .
devcontainer exec --workspace-folder . nvim
```

`codeart.sh` در `mcr.microsoft.com/devcontainers/base:ubuntu-24.04` آزمایش شده است و ایمیج‌های دبیان و اوبونتو را روی x86_64 و arm64 پشتیبانی می‌کند. برای وصل شدن با `--remote-ui`، سرور را در یک نشست exec اجرا کنید (`CODEART_REMOTE=1 nvim --headless --listen /tmp/codeart.sock`) و با `devcontainer exec --workspace-folder . nvim --remote-ui --server /tmp/codeart.sock` وصل شوید؛ سرور وقتی قطع اتصال کنید متوقف می‌شود.
