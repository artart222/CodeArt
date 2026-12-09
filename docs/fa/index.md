# CodeArt

**یک IDE سریع و کامل بر پایهٔ Neovim که با Lua نوشته شده.** مخزن را clone کنید و نصب‌کننده را اجرا کنید؛ داشبورد، درخت فایل، جست‌وجوی فازی، LSP با تکمیل خودکار، قالب‌بندی و lint، treesitter، دیباگ، اجرای تست‌ها، اجرای کارهای پروژه، ابزارهای git و چند تم آماده‌اند. تغییرات شخصی شما در پوشهٔ `user/` می‌ماند که git آن را نادیده می‌گیرد و به‌روزرسانی‌ها هیچ‌وقت به آن دست نمی‌زنند.

[نصب CodeArt](installation.md){ .md-button .md-button--primary }
[کد در GitHub](https://github.com/artart222/CodeArt){ .md-button }

![دموی CodeArt](https://raw.githubusercontent.com/artart222/CodeArt/main/docs/assets/demo.gif)

## نصب

به **Neovim 0.12 یا جدیدتر**، git، یک کامپایلر C، [`tree-sitter-cli`](https://github.com/tree-sitter/tree-sitter/tree/master/crates/cli) نسخهٔ 0.26.1 یا جدیدتر، ripgrep، fd و یک [Nerd Font](https://www.nerdfonts.com/) نیاز دارد. نصب‌کننده‌ها هر چه کم باشد را نصب می‌کنند. اول از پیکربندی فعلی‌تان نسخهٔ پشتیبان بگیرید.

=== "Linux و macOS"

    ```bash
    git clone https://github.com/artart222/CodeArt ~/.config/nvim
    bash ~/.config/nvim/installer/linux-mac.sh
    ```

=== "Windows"

    در PowerShell با دسترسی administrator:

    ```powershell
    git clone https://github.com/artart222/CodeArt $HOME\AppData\Local\nvim
    powershell.exe -executionpolicy bypass -file $HOME\AppData\Local\nvim\installer\windows.ps1
    ```

بعد Neovim را باز کنید، صبر کنید افزونه‌ها نصب شوند، آن را دوباره باز کنید و با `:CodeArtSetup` زبان‌ها، تم و افزونه‌ها را انتخاب کنید. `:checkhealth codeart` می‌گوید اگر چیزی کم است. نصب از صفر روی Ubuntu، Debian، Fedora، Arch، Alpine، macOS و Windows با هر تغییر آزمایش می‌شود؛ جزئیات هر سیستم در صفحهٔ [نصب](installation.md) آمده است.

## چه چیزهایی دارد

- **اجرای سریع:** افزونه‌ها با [lazy.nvim](https://github.com/folke/lazy.nvim) مدیریت می‌شوند و فقط وقتی لازم باشند بارگذاری می‌شوند. نسخهٔ افزونه‌ها در `lazy-lock.json` ثابت شده است. روی یک Apple M5 Pro با Neovim 0.12.6، اجرای `nvim` حدود ۲۲ میلی‌ثانیه (با ۴ افزونهٔ بارگذاری‌شده) و باز کردن یک فایل Lua حدود ۸۲ میلی‌ثانیه طول می‌کشد.
- **LSP آماده:** [mason.nvim](https://github.com/mason-org/mason.nvim) سرورهای زبان را نصب می‌کند (`:LspInstall <server>`)، [blink.cmp](https://github.com/saghen/blink.cmp) تکمیل خودکار و راهنمای امضای تابع را نشان می‌دهد و یک راهنمای کوچک در انتهای خط، پارامتری را که در حال نوشتنش هستید مشخص می‌کند.
- **اجرای تست‌ها:** [neotest](https://github.com/nvim-neotest/neotest) با یک adapter برای هر بستهٔ زبان؛ اجرای نزدیک‌ترین تست، فایل یا کل پروژه و دیباگ یک تست (`<leader>T`). صفحهٔ [اجرای تست‌ها](testing.md).
- **اجرا و ساخت پروژه:** [overseer.nvim](https://github.com/stevearc/overseer.nvim) کارهای Makefile، npm، Cargo، Go و VS Code را اجرا می‌کند (`<leader>R`، `:CodeArtBuild`). صفحهٔ [اجرا و ساخت پروژه](running.md).
- **افزونه‌های اختیاری:** گروه‌های editing (flash، text objectها، grug-far)، git (diffview-plus)، notebooks (اجرای نوت‌بوک‌های Jupyter) و android (تسک‌های Gradle، دستگاه‌ها، logcat و شبیه‌ساز)، به‌طور پیش‌فرض خاموش. صفحه‌های [افزونه‌های اختیاری](extras.md) و [نوت‌بوک‌ها](notebooks.md).
- **قالب‌بندی و lint:** [conform.nvim](https://github.com/stevearc/conform.nvim) (قالب‌بندی هنگام ذخیره، با LSP به‌عنوان جایگزین) و [nvim-lint](https://github.com/mfussenegger/nvim-lint).
- **جست‌وجو:** [Telescope](https://github.com/nvim-telescope/telescope.nvim) یا picker افزونهٔ [snacks.nvim](https://github.com/folke/snacks.nvim)، به انتخاب خودتان (`config.picker`).
- **مرور فایل‌ها:** [neo-tree](https://github.com/nvim-neo-tree/neo-tree.nvim)، [bufferline](https://github.com/akinsho/bufferline.nvim)، [which-key](https://github.com/folke/which-key.nvim) و یک داشبورد.
- **تم‌ها:** Enfocado (پیش‌فرض)، Tokyonight، Nightfly، Moonfly، Nordic، Onedark و Catppuccin، با انتخاب‌گر تم و پیش‌نمایش زنده (`<leader>cp`).
- **یک فایل تنظیمات:** فایل `user/settings.lua` در git نادیده گرفته می‌شود و روی تنظیمات پیش‌فرض ادغام می‌شود؛ بنابراین `:CodeArtUpdate` هیچ‌وقت با تغییرات شما تداخل پیدا نمی‌کند.

## تصویرها

=== "داشبورد"

    ![داشبورد با تم پیش‌فرض Enfocado](https://raw.githubusercontent.com/artart222/CodeArt/main/docs/assets/screenshots/dashboard.png)

=== "تکمیل خودکار"

    ![تکمیل خودکار LSP با مستندات و diagnostics](https://raw.githubusercontent.com/artart222/CodeArt/main/docs/assets/screenshots/lsp-completion.png)

=== "درخت فایل"

    ![neo-tree، علامت‌های git، bufferline و نوار وضعیت با تم Nordic](https://raw.githubusercontent.com/artart222/CodeArt/main/docs/assets/screenshots/file-tree.png)

=== "جست‌وجو"

    ![جست‌وجوی فایل با Telescope و پیش‌نمایش، تم Tokyonight](https://raw.githubusercontent.com/artart222/CodeArt/main/docs/assets/screenshots/picker-telescope.png)

    ![picker افزونهٔ snacks.nvim با تم Onedark](https://raw.githubusercontent.com/artart222/CodeArt/main/docs/assets/screenshots/picker-snacks.png)

=== "کلیدها"

    ![which-key با کلیدهای LSP، تم Nightfly](https://raw.githubusercontent.com/artart222/CodeArt/main/docs/assets/screenshots/which-key.png)

## مقایسه با بقیه

همهٔ این‌ها انتخاب‌های خوبی‌اند و هر کدام به کار گروهی می‌آید.

| | مدل | چه چیزی را ویرایش می‌کنید | به‌روزرسانی |
| --- | --- | --- | --- |
| **CodeArt** | یک پیکربندی کامل که در `~/.config/nvim` کلون می‌شود | پوشهٔ `user/` که git نادیده‌اش می‌گیرد | `:CodeArtUpdate`، با امکان برگشت |
| [LazyVim](https://github.com/LazyVim/LazyVim) | افزونه‌ای که یک پیکربندی آغازین import می‌کند | فایل‌های خودتان در `lua/config/` و `lua/plugins/` | `:Lazy update` |
| [AstroNvim](https://github.com/AstroNvim/AstroNvim) | افزونه‌ای که یک قالب پیکربندی import می‌کند | spec افزونه‌ها در پیکربندی خودتان؛ بسته‌های AstroCommunity | `:Lazy update`، در همان نسخهٔ اصلی |
| [NvChad](https://github.com/NvChad/NvChad) | افزونه‌ای که یک پیکربندی آغازین import می‌کند | `chadrc.lua` و spec افزونه‌های خودتان | `:Lazy update` |
| [kickstart.nvim](https://github.com/nvim-lua/kickstart.nvim) | یک نقطهٔ شروع تک‌فایلی با توضیح کامل | همه چیز | تغییرات upstream را خودتان ادغام می‌کنید |

از یکی از این‌ها یا از LunarVim می‌آیید؟ صفحهٔ [آمدن از پیکربندی دیگر](coming-from.md) تنظیمات آن‌ها را به CodeArt ترجمه می‌کند.

## امتحان کردن بدون دست زدن به پیکربندی فعلی

با متغیر `NVIM_APPNAME`، CodeArt پوشه‌های جداگانه‌ای برای پیکربندی، داده‌ها، وضعیت و کش خودش دارد و تنظیمات فعلی شما دست‌نخورده می‌ماند:

```bash
git clone https://github.com/artart222/CodeArt ~/.config/codeart
NVIM_APPNAME=codeart nvim
```

برای پیش‌نیازها و نصب کامل، صفحهٔ [نصب](installation.md) را ببینید.

## صفحه‌های بعدی

- [نصب](installation.md): پیش‌نیازها، نصب و حذف
- [راه‌اندازی سریع](setup.md): انتخاب زبان‌ها، تم و افزونه‌ها با `:CodeArtSetup`
- [به‌روزرسانی](update.md)
- [پیکربندی](configuration.md): فایل تنظیمات و گزینه‌های مهم
- [کلیدهای میانبر](keymaps.md)
- [اجرای تست‌ها](testing.md) و [اجرا و ساخت پروژه](running.md)
- [افزونه‌های اختیاری](extras.md)
- [نوت‌بوک‌ها](notebooks.md)
- [آمدن از پیکربندی دیگر](coming-from.md): LunarVim، LazyVim، AstroNvim، NvChad و kickstart.nvim
- [عیب‌یابی](troubleshooting.md): `:checkhealth codeart` و خطاهای رایج
- مستندات کامل به انگلیسی: [artart222.github.io/CodeArt](https://artart222.github.io/CodeArt/)

CodeArt به **Neovim 0.12 یا جدیدتر** نیاز دارد و تحت مجوز [GPL-3.0](https://github.com/artart222/CodeArt/blob/main/LICENSE) منتشر شده است.

!!! note "دربارهٔ این ترجمه"
    این صفحه‌ها ترجمهٔ بخش‌های اصلی مستندات‌اند. اگر جایی با نسخهٔ انگلیسی فرق داشت، نسخهٔ انگلیسی معتبر است. برای پیشنهاد اصلاح، از دکمهٔ ویرایش بالای هر صفحه استفاده کنید یا در [Discord](https://discord.gg/mhy9aK9Qzp) خبر بدهید.
