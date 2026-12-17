# نصب

پیش از نصب، از پیکربندی فعلی Neovim خود نسخهٔ پشتیبان بگیرید.

## پیش‌نیازها

- **Neovim 0.12 یا جدیدتر** (روی نسخه‌های قدیمی‌تر، CodeArt بارگذاری نمی‌شود)
- **[`tree-sitter-cli`](https://github.com/tree-sitter/tree-sitter/tree/master/crates/cli) نسخهٔ 0.26.1 یا بالاتر** در `PATH`، برای ساختن parserهای Treesitter (از مدیر بستهٔ سیستم‌عامل، [فایل اجرایی انتشارها](https://github.com/tree-sitter/tree-sitter/releases) یا cargo)
- git، یک کامپایلر C، make، ripgrep، fd و unzip
- Node.js و Python 3 (همراه `venv`) برای سرورهای زبانی که Mason با npm یا pip نصب می‌کند، مثل basedpyright برای Python
- یک [Nerd Font](https://www.nerdfonts.com/) در ترمینال (اسکریپت‌های نصب فونت JetBrains Mono Nerd Font را نصب می‌کنند)

اسکریپت‌های نصب زیر همهٔ این‌ها را آماده می‌کنند و با هر تغییر در `main` و هر هفته آزمایش می‌شوند (بخش «سیستم‌های آزمایش‌شده» پایین‌تر).

## لینوکس و macOS {#linux-and-macos}

```bash
git clone https://github.com/artart222/CodeArt ~/.config/nvim
bash ~/.config/nvim/installer/linux-mac.sh
```

اسکریپت مدیر بستهٔ شما را پیدا می‌کند (apt، dnf، pacman، zypper، apk، emerge یا Homebrew)، هر چه کم است نصب می‌کند و رمز عبور را از طریق `sudo` می‌پرسد (در کانتینر آن را با کاربر root اجرا کنید). چند دقیقه طول می‌کشد. بعد به بخش «بعد از نصب» بروید.

اگر Neovim توزیع شما قدیمی‌تر از 0.12 یا tree-sitter CLI آن قدیمی‌تر از 0.26.1 باشد، اسکریپت نسخهٔ رسمی را دانلود می‌کند: Neovim در `~/.local/share/codeart/nvim` با پیوند `~/.local/bin/nvim`، و CLI در `~/.local/bin/tree-sitter` (لینوکس با glibc روی x86_64 و arm64). مطمئن شوید `~/.local/bin` در `PATH` است؛ اگر اسکریپت چیزی آنجا گذاشته باشد یادآوری می‌کند:

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc   # یا ~/.zshrc
```

با `CODEART_SKIP_FONT=1` دانلود Nerd Font انجام نمی‌شود (مثلاً روی سروری که با SSH به آن وصل می‌شوید؛ فونت باید روی رایانه‌ای نصب باشد که ترمینال روی آن اجرا می‌شود).

### اوبونتو و دبیان

اوبونتو 24.04 نسخهٔ 0.9 و دبیان 13 نسخهٔ 0.10 از Neovim را دارند، پس اسکریپت Neovim و tree-sitter CLI را از انتشارهای رسمی در `~/.local/bin` نصب می‌کند. در دبیان و اوبونتو نام fd برابر `fdfind` است و اسکریپت آن را با نام `~/.local/bin/fd` پیوند می‌دهد. بستهٔ `python3-venv` را هم که Mason برای ابزارهای Python لازم دارد نصب می‌کند.

### فدورا و آرچ

همه چیز از dnf یا pacman نصب می‌شود.

### آلپاین

همه چیز از apk نصب می‌شود، از جمله `lua-language-server`: نسخهٔ Mason آن به glibc نیاز دارد، پس روی سیستم‌های musl، CodeArt ابزاری را که از قبل در `PATH` هست به کار می‌برد و نسخهٔ Mason را نصب نمی‌کند (`:CodeArtLanguages` کنار آن «(system)» می‌نویسد).

### openSUSE و Gentoo

اسکریپت zypper و emerge را پشتیبانی می‌کند، اما این دو در CI آزمایش نمی‌شوند. اگر چیزی کم باشد، `:checkhealth codeart` دستور نصبش را نشان می‌دهد.

### macOS

اگر [Homebrew](https://brew.sh) نصب نباشد، اسکریپت اول آن را نصب می‌کند و بقیه را با آن. کامپایلر C از ابزارهای خط فرمان اپل می‌آید (`xcode-select --install`).

## ویندوز

PowerShell را **با دسترسی مدیر (Administrator)** باز کنید:

```powershell
git clone https://github.com/artart222/CodeArt $HOME\AppData\Local\nvim
powershell.exe -executionpolicy bypass -file $HOME\AppData\Local\nvim\installer\windows.ps1
```

اسکریپت Neovim، Git، Python، Node.js، MinGW (gcc)، make، 7zip، ripgrep، fd، tree-sitter CLI و فونت JetBrains Mono Nerd Font را نصب می‌کند و هر چه از قبل نصب باشد را رد می‌کند. از [winget](https://learn.microsoft.com/windows/package-manager/winget/) استفاده می‌کند که با ویندوز 10 و 11 به نام «App Installer» می‌آید، و برای هر چیزی که winget نتواند نصب کند یا وقتی winget نباشد، سراغ [Chocolatey](https://chocolatey.org) می‌رود (و اگر لازم باشد آن را نصب می‌کند). بعد از آن یک ترمینال تازه باز کنید تا `PATH` جدید خوانده شود.

برای انتخاب مدیر بسته، `-PackageManager choco` (فقط Chocolatey، مثل پیش از 2.9) یا `-PackageManager winget` (فقط winget، بدون جایگزین) را اضافه کنید؛ `-DryRun` فقط نشان می‌دهد چه چیزی نصب می‌شود و چیزی را تغییر نمی‌دهد. اگر چیزی نصب نشود، اسکریپت با خطا تمام می‌شود و نام آن را می‌گوید.

از WSL استفاده می‌کنید؟ مراحل لینوکس را داخل توزیع خود دنبال کنید؛ بخش [ویندوز و WSL](#windows-and-wsl) را در پایین ببینید.

## ویندوز و WSL {#windows-and-wsl}

CodeArt هم مستقیم روی ویندوز (با اسکریپت نصب بالا) و هم داخل [WSL](https://learn.microsoft.com/windows/wsl/install) اجرا می‌شود. کدام را انتخاب کنید:

- **WSL** وقتی بهتر است که پروژه‌های شما به ابزارهای لینوکسی وابسته‌اند (make، اسکریپت‌های شل، C/C++ با gcc، Nix، Docker). در PowerShell مدیر `wsl --install` را اجرا کنید، سیستم را دوباره راه‌اندازی کنید، Ubuntu را باز کنید و مراحل [لینوکس و macOS](#linux-and-macos) را دنبال کنید. پروژه‌ها را داخل فایل‌سیستم WSL (`~/...`) نگه دارید، نه زیر `/mnt/c` که دسترسی به فایل در آن خیلی کندتر است. [win32yank](https://github.com/equalsraf/win32yank) را در سمت ویندوز نصب کنید (`winget install equalsraf.win32yank` یا `scoop install win32yank`) تا کلیپ‌بورد Neovim به ویندوز برسد؛ اگر نباشد `:checkhealth codeart` هشدار می‌دهد.
- **ویندوز مستقیم** برای .NET، PowerShell و ابزارهای مخصوص ویندوز بهتر است. ابزارهای همهٔ بسته‌های زبان روی ویندوز هم با Mason نصب می‌شوند، به‌جز Nix (فقط در WSL).

در هر دو حالت:

- **فونت:** اسکریپت نصب، فونت JetBrains Mono Nerd Font را روی ویندوز نصب می‌کند. در [Windows Terminal](https://aka.ms/terminal) به *Settings* بروید، پروفایل خود (PowerShell یا Ubuntu) را انتخاب کنید، سپس در *Appearance* گزینهٔ *Font face* را روی `JetBrainsMono Nerd Font` بگذارید. فونت تنظیم ویندوز است، پس WSL هم همان فونت را دارد و داخل WSL چیزی لازم نیست.
- **PowerShell:** `"powershell"` را به `languages` در `user/settings.lua` اضافه کنید تا PowerShell Editor Services (تکمیل، عیب‌یابی PSScriptAnalyzer، قالب‌بندی و دیباگ) فعال شود. PowerShell 7 را ترجیح می‌دهد (`winget install Microsoft.PowerShell`) و اگر نباشد از Windows PowerShell 5.1 استفاده می‌کند. قالب‌های اجرا در هر دو کار می‌کنند: جایی که 5.1 عملگر `&&` ندارد، CodeArt دستورها را با `;` و `if ($?)` پشت هم می‌گذارد (ببینید [اجرا و ساخت پروژه](running.md)).
- **راه دور:** برای ویرایش یک سرور لینوکسی از ویندوز، صفحهٔ [راه دور و کانتینرها](remote.md#windows) را ببینید.

## سیستم‌های آزمایش‌شده

[گردش‌کار Install](https://github.com/artart222/CodeArt/actions/workflows/install.yml) با هر تغییر در `main` و هر هفته یک نصب تازه مثل بالا انجام می‌دهد: روی اوبونتو 24.04، دبیان پایدار، فدورا، آرچ و آلپاین (در کانتینر) و ویندوز، و [گردش‌کار Install (macOS)](https://github.com/artart222/CodeArt/actions/workflows/install-macos.yml) همین کار را روی macOS انجام می‌دهد. CodeArt را در پوشهٔ پیکربندی کلون می‌کند، اسکریپت نصب را اجرا می‌کند، افزونه‌ها و بسته‌های زبان `lua` و `python` را نصب می‌کند، بررسی می‌کند که سرورهای زبان اجرا شوند، و اگر `:checkhealth codeart` خطا (ERROR) گزارش کند یا نصب یک فایل ردیابی‌شده را تغییر دهد، شکست می‌خورد.

## بعد از نصب

1. Neovim را باز کنید و صبر کنید تا lazy.nvim افزونه‌ها را نصب کند (نسخه‌های ثبت‌شده در `lazy-lock.json`).
2. Neovim را دوباره باز کنید.
3. با `:CodeArtSetup` زبان‌ها، تم و افزونه‌ها را انتخاب کنید ([راه‌اندازی سریع](setup.md)) و Neovim را یک بار دیگر باز کنید؛ ابزارهای زبان‌های انتخابی در پس‌زمینه نصب می‌شوند.
4. با `:checkhealth codeart` ببینید چیزی کم نیست؛ دستور نصب مخصوص سیستم شما را هم نشان می‌دهد.

اگر آیکون‌ها به شکل مربع یا علامت سؤال دیده می‌شوند، فونت ترمینال را روی یک Nerd Font (مثلاً JetBrains Mono Nerd Font) بگذارید.

## امتحان CodeArt در کنار پیکربندی فعلی

Neovim پیکربندی را از `~/.config/$NVIM_APPNAME` می‌خواند و افزونه‌ها، وضعیت و کش را هم با همین نام جدا نگه می‌دارد. پس می‌توانید CodeArt را کنار تنظیمات فعلی‌تان اجرا کنید:

```bash
git clone https://github.com/artart222/CodeArt ~/.config/codeart
NVIM_APPNAME=codeart nvim
```

در اولین اجرا lazy.nvim افزونه‌ها را نصب می‌کند؛ وقتی تمام شد Neovim را دوباره باز کنید. پیش‌نیازهای بالا همچنان لازم‌اند؛ در این روش به اسکریپت‌های نصب نیازی نیست، اما Neovim، `tree-sitter-cli`، ripgrep، fd و یک Nerd Font را باید خودتان نصب کنید.

برای دائمی کردنش، یک alias مثل `alias codeart='NVIM_APPNAME=codeart nvim'` به فایل تنظیمات شل خود اضافه کنید. در ویندوز (PowerShell) مخزن را در `$HOME\AppData\Local\codeart` کلون کنید و `$env:NVIM_APPNAME = "codeart"; nvim` را اجرا کنید.

## به‌روزرسانی

داخل Neovim دستور `:CodeArtUpdate` را اجرا کنید. این دستور CodeArt و افزونه‌هایش را به‌روز می‌کند (`git fetch` و fast-forward، سپس نصب نسخه‌های ثبت‌شدهٔ افزونه‌ها، ابزارهای Mason و parserهای Treesitter)، اما خود Neovim را نه. جزئیات در صفحهٔ [به‌روزرسانی](update.md) است.

## حذف

CodeArt برنامهٔ حذف ندارد. پوشهٔ پیکربندی و پوشه‌هایی را که Neovim برایش ساخته پاک کنید:

```bash
# لینوکس و macOS (نصب پیش‌فرض در ~/.config/nvim)
rm -rf ~/.config/nvim ~/.local/share/nvim ~/.local/state/nvim ~/.cache/nvim
```

```powershell
# ویندوز
Remove-Item -Recurse -Force $HOME\AppData\Local\nvim, $HOME\AppData\Local\nvim-data
```

اگر با `NVIM_APPNAME=codeart` نصب کرده‌اید، در این مسیرها به جای `nvim` بنویسید `codeart`. اگر می‌خواهید تنظیماتتان بماند، اول از `user/settings.lua` نسخهٔ پشتیبان بگیرید. ابزارهایی که اسکریپت‌های نصب اضافه کرده‌اند (Neovim، ripgrep، fd، فونت‌ها و ...) سر جایشان می‌مانند؛ اگر لازمشان ندارید، با مدیر بستهٔ سیستم‌عامل حذفشان کنید.
