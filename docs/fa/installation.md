# نصب

پیش از نصب، از پیکربندی فعلی Neovim خود نسخهٔ پشتیبان بگیرید.

## پیش‌نیازها

- **Neovim 0.12 یا جدیدتر** (روی نسخه‌های قدیمی‌تر، CodeArt بارگذاری نمی‌شود)
- **[`tree-sitter-cli`](https://github.com/tree-sitter/tree-sitter/tree/master/crates/cli) نسخهٔ 0.26.1 یا بالاتر** در `PATH` (از مدیر بستهٔ سیستم‌عامل یا cargo نصب کنید، **نه** از بستهٔ npm)
- git، یک کامپایلر C، make، ripgrep و fd (اسکریپت‌های نصب تلاش می‌کنند این‌ها را نصب کنند)
- یک [Nerd Font](https://www.nerdfonts.com/) در ترمینال (اسکریپت نصب فونت JetBrains Mono را دانلود می‌کند)

## لینوکس و macOS

```bash
git clone https://github.com/artart222/CodeArt ~/.config/nvim
chmod +x ~/.config/nvim/installer/linux-mac.sh
exec ~/.config/nvim/installer/linux-mac.sh
```

### دبیان و اوبونتو

بستهٔ `neovim` در نسخه‌های پایدار دبیان و اوبونتو معمولاً قدیمی‌تر از 0.12 است. اسکریپت نصب در این حالت پیامی قرمز نشان می‌دهد و نصب Neovim را رد می‌کند. Neovim 0.12 یا جدیدتر را خودتان نصب کنید (از backports، AppImage یا [صفحهٔ انتشارهای Neovim](https://github.com/neovim/neovim/releases)) و بعد ادامه دهید.

## ویندوز

PowerShell را **با دسترسی مدیر (Administrator)** باز کنید:

```powershell
git clone https://github.com/artart222/CodeArt $HOME\AppData\Local\nvim
powershell.exe -executionpolicy bypass -file $HOME\AppData\Local\nvim\installer\windows.ps1
```

## بعد از نصب

1. Neovim را باز کنید.
2. دستور `:Lazy sync` را اجرا کنید.
3. Neovim را دوباره باز کنید.
4. با `:CodeArtSetup` زبان‌ها، تم و افزونه‌ها را انتخاب کنید ([راه‌اندازی سریع](setup.md)) و Neovim را یک بار دیگر باز کنید.
5. با `:checkhealth codeart` ببینید ابزار خارجی‌ای کم نیست؛ دستور نصب مخصوص سیستم شما را هم نشان می‌دهد.
6. ابزارهای زبان‌هایی را که لازم دارید نصب کنید؛ برای نمونه `:LspInstall lua_ls` برای سرور زبان Lua و `:TSInstall lua` برای parser آن.

اگر آیکون‌ها به شکل مربع یا علامت سؤال دیده می‌شوند، فونت ترمینال را روی یک Nerd Font (مثلاً JetBrains Mono Nerd Font) بگذارید.

## امتحان CodeArt در کنار پیکربندی فعلی

Neovim پیکربندی را از `~/.config/$NVIM_APPNAME` می‌خواند و افزونه‌ها، وضعیت و کش را هم با همین نام جدا نگه می‌دارد. پس می‌توانید CodeArt را کنار تنظیمات فعلی‌تان اجرا کنید:

```bash
git clone https://github.com/artart222/CodeArt ~/.config/codeart
NVIM_APPNAME=codeart nvim
```

در اولین اجرا lazy.nvim افزونه‌ها را نصب می‌کند. `:Lazy sync` را اجرا کنید و Neovim را دوباره باز کنید. پیش‌نیازهای بالا همچنان لازم‌اند؛ در این روش به اسکریپت‌های نصب نیازی نیست، اما Neovim، `tree-sitter-cli`، ripgrep، fd و یک Nerd Font را باید خودتان نصب کنید.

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

اگر با `NVIM_APPNAME=codeart` نصب کرده‌اید، در این مسیرها به جای `nvim` بنویسید `codeart`. اگر می‌خواهید تنظیماتتان بماند، اول از `codeart_settings.lua` نسخهٔ پشتیبان بگیرید. ابزارهایی که اسکریپت‌های نصب اضافه کرده‌اند (Neovim، ripgrep، fd، فونت‌ها و ...) سر جایشان می‌مانند؛ اگر لازمشان ندارید، با مدیر بستهٔ سیستم‌عامل حذفشان کنید.
