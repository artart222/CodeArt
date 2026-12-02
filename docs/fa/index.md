# CodeArt

CodeArt یک پیکربندی همه‌منظوره برای Neovim است که با Lua نوشته شده (به اصطلاح یک «توزیع»). با نصب آن یک محیط آماده شبیه IDE دارید: داشبورد، درخت فایل، جست‌وجوی فازی، LSP با تکمیل خودکار، قالب‌بندی و lint، رنگ‌آمیزی با treesitter، دیباگ، ابزارهای git و چند تم. همهٔ تغییرات شخصی شما هم در یک فایل تنظیمات می‌ماند که به‌روزرسانی‌ها هیچ‌وقت به آن دست نمی‌زنند.

![دموی CodeArt](https://raw.githubusercontent.com/artart222/CodeArt/main/docs/assets/demo.gif)

## ویژگی‌های اصلی

- **اجرای سریع:** افزونه‌ها با [lazy.nvim](https://github.com/folke/lazy.nvim) مدیریت می‌شوند و فقط وقتی لازم باشند بارگذاری می‌شوند. نسخهٔ افزونه‌ها در `lazy-lock.json` ثابت شده است. روی یک Apple M5 Pro با Neovim 0.12.6، اجرای `nvim` حدود ۲۲ میلی‌ثانیه (با ۴ افزونهٔ بارگذاری‌شده) و باز کردن یک فایل Lua حدود ۸۲ میلی‌ثانیه طول می‌کشد.
- **LSP آماده:** [mason.nvim](https://github.com/mason-org/mason.nvim) سرورهای زبان را نصب می‌کند (`:LspInstall <server>`)، [blink.cmp](https://github.com/saghen/blink.cmp) تکمیل خودکار و راهنمای امضای تابع را نشان می‌دهد و یک راهنمای کوچک در انتهای خط، پارامتری را که در حال نوشتنش هستید مشخص می‌کند.
- **اجرای تست‌ها:** [neotest](https://github.com/nvim-neotest/neotest) با یک adapter برای هر بستهٔ زبان؛ اجرای نزدیک‌ترین تست، فایل یا کل پروژه و دیباگ یک تست (`<leader>T`). صفحهٔ [اجرای تست‌ها](testing.md).
- **اجرا و ساخت پروژه:** [overseer.nvim](https://github.com/stevearc/overseer.nvim) کارهای Makefile، npm، Cargo، Go و VS Code را اجرا می‌کند (`<leader>R`، `:CodeArtBuild`). صفحهٔ [اجرا و ساخت پروژه](running.md).
- **افزونه‌های اختیاری:** گروه‌های editing (flash، text objectها، grug-far) و git (diffview-plus)، به‌طور پیش‌فرض خاموش. صفحهٔ [افزونه‌های اختیاری](extras.md).
- **قالب‌بندی و lint:** [conform.nvim](https://github.com/stevearc/conform.nvim) (قالب‌بندی هنگام ذخیره، با LSP به‌عنوان جایگزین) و [nvim-lint](https://github.com/mfussenegger/nvim-lint).
- **جست‌وجو:** [Telescope](https://github.com/nvim-telescope/telescope.nvim) یا picker افزونهٔ [snacks.nvim](https://github.com/folke/snacks.nvim)، به انتخاب خودتان (`config.picker`).
- **مرور فایل‌ها:** [neo-tree](https://github.com/nvim-neo-tree/neo-tree.nvim)، [bufferline](https://github.com/akinsho/bufferline.nvim)، [which-key](https://github.com/folke/which-key.nvim) و یک داشبورد.
- **تم‌ها:** Enfocado (پیش‌فرض)، Tokyonight، Nightfly، Moonfly، Nordic، Onedark و Catppuccin، با انتخاب‌گر تم و پیش‌نمایش زنده (`<leader>cp`).
- **یک فایل تنظیمات:** فایل `codeart_settings.lua` در git نادیده گرفته می‌شود و روی تنظیمات پیش‌فرض ادغام می‌شود؛ بنابراین `:CodeArtUpdate` هیچ‌وقت با تغییرات شما تداخل پیدا نمی‌کند.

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
- [آمدن از پیکربندی دیگر](coming-from.md): LunarVim، LazyVim، AstroNvim، NvChad و kickstart.nvim
- [عیب‌یابی](troubleshooting.md): `:checkhealth codeart` و خطاهای رایج
- مستندات کامل به انگلیسی: [artart222.github.io/CodeArt](https://artart222.github.io/CodeArt/)

CodeArt به **Neovim 0.12 یا جدیدتر** نیاز دارد و تحت مجوز [GPL-3.0](https://github.com/artart222/CodeArt/blob/main/LICENSE) منتشر شده است.

!!! note "دربارهٔ این ترجمه"
    این صفحه‌ها ترجمهٔ بخش‌های اصلی مستندات‌اند. اگر جایی با نسخهٔ انگلیسی فرق داشت، نسخهٔ انگلیسی معتبر است. برای پیشنهاد اصلاح، از دکمهٔ ویرایش بالای هر صفحه استفاده کنید یا در [Discord](https://discord.gg/mhy9aK9Qzp) خبر بدهید.
