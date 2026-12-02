# عیب‌یابی

اول **`:checkhealth codeart`** را اجرا کنید. بعد `:checkhealth` (یا `:checkhealth vim.lsp` و `:checkhealth nvim-treesitter`) و `:Lazy` را ببینید تا معلوم شود کدام افزونه نصب یا بارگذاری نشده است. `:messages` پیام‌های قبلی را نشان می‌دهد.

## `:checkhealth codeart` چه چیزهایی را بررسی می‌کند

برای هر مشکل راه‌حل آن را می‌گوید و برای برنامه‌ای که نصب نیست، دستور نصب مخصوص سیستم شما را نشان می‌دهد: Homebrew در macOS، winget در ویندوز و apt، pacman، dnf، zypper یا apk در لینوکس (اولین موردی که پیدا شود).

| بخش | چه چیزی بررسی می‌شود |
|-----|------------------------|
| Neovim | نسخه (0.12 یا جدیدتر) و اینکه نسخهٔ توسعه (nightly) است یا نه |
| Settings | بارگذاری `codeart_settings.lua`؛ کلیدهای ناشناخته (با پیشنهاد «منظورتان این بود؟»)؛ **نوع اشتباه مقدارها**، مثلاً `languages = "python"` به جای `{ "python" }` یا `disable_plugins.lspsaga = "yes"`؛ انتقال معوق `lua/user_settings.lua` ویرایش‌شده؛ picker فعال |
| Language packs | بسته‌های فعال، ابزارها و parserهایی که هنوز نصب نشده‌اند و ابزارهایی که به‌خاطر نبودن runtime کنار گذاشته شده‌اند |
| Runtimes for your language packs | فقط برنامه‌هایی که بسته‌های **شما** لازم دارند: Node.js و npm، Python، Go، cargo، Java (نسخهٔ 25 یا جدیدتر برای jdtls فعلی) و dotnet |
| External tools | git، کامپایلر C، ripgrep، fd و `tree-sitter` CLI (نسخهٔ 0.26.1 یا جدیدتر) |
| Clipboard | ابزار clipboardی که Neovim پیدا کرده (pbcopy، xclip، xsel، wl-copy، win32yank و ...)؛ روی SSH دربارهٔ OSC 52 توضیح می‌دهد |
| Icons (Nerd Font) | نصب بودن یک Nerd Font (با `fc-list` در لینوکس و macOS) و یادآوری انتخاب آن در ترمینال |
| Updates (:CodeArtUpdate) | اینکه پیکربندی یک clone از git با شاخهٔ upstream است، و فهرست تغییرات محلی فایل‌های ردیابی‌شده (که جلوی `:CodeArtUpdate` را می‌گیرند) |

## `:CodeArtUpdate` متوقف شد یا خطا داد

- **«CodeArt was not updated: you changed files that the update may replace»:** فایل‌هایی را که git ردیابی می‌کند تغییر داده‌اید. هیچ چیز عوض نشده است. تنظیمات خودتان را به `codeart_settings.lua` منتقل کنید و فایل‌ها را برگردانید (`git -C ~/.config/nvim checkout -- <file>`)، یا `:CodeArtUpdate stash` را اجرا کنید تا تغییرات در طول به‌روزرسانی حفظ شوند. تغییر `lazy-lock.json` معمولاً از `:Lazy update` است و برگرداندنش بی‌خطر است. صفحهٔ [به‌روزرسانی](update.md) را ببینید.
- **دسترسی به مخزن ممکن نبود:** اتصال اینترنت را بررسی کنید و دوباره امتحان کنید. چیزی تغییر نکرده است.
- **commit محلی:** پیکربندی شما commitهایی دارد که روی مخزن اصلی نیستند. خودتان `git -C ~/.config/nvim pull --rebase` را اجرا کنید.
- **شاخهٔ upstream ندارد:** روی شاخهٔ دیگری هستید. `git -C ~/.config/nvim switch main` را اجرا کنید.
- **(`:CodeArtUpdate stash`) تغییرات شما با به‌روزرسانی تداخل دارد:** CodeArt به‌روز شده و تغییرات شما در یک git stash و یک patch در `stdpath("state")/codeart/backups/` مانده است. با دستور `git stash apply` یا `git apply --3way` که در پیام آمده برشان گردانید.
- **یک ابزار Mason یا parser به‌روز نشد:** خلاصهٔ پایانی آن را نام می‌برد و مراحل دیگر اجرا شده‌اند. برای دیدن خطا `:Mason` را باز کنید یا `:TSUpdate` را اجرا کنید.

## خطای «module 'utils' not found» (یا `user_settings` و `plugins.…`) بعد از نسخهٔ 2.5

در CodeArt 2.5 ماژول‌های Lua به `lua/codeart/` منتقل شده‌اند و `codeart_settings.lua` (یا یکی از بسته‌های زبان شما) هنوز نام قدیمی را به کار می‌برد. پیام خطا نام جدید را می‌گوید، مثلاً `require("codeart.utils")` به جای `require("utils")`:

| نام قدیمی | نام جدید |
|-----------|-----------|
| `require("user_settings")` | `require("codeart.settings")` |
| `require("utils")` | `require("codeart.utils")` |
| `require("settings")` | `require("codeart.options")` |
| `require("maps")` | `require("codeart.maps")` |
| `require("theme")` | `require("codeart.theme")` |
| `require("plugins")` و `require("plugins.<name>")` | `require("codeart.plugins")` و `require("codeart.plugins.<name>")` |

جزئیات بیشتر در [راهنمای مهاجرت (انگلیسی)](https://artart222.github.io/CodeArt/migration/) است.

## یک تنظیم نوع اشتباه دارد

`:checkhealth codeart` آن را گزارش می‌دهد، مثلاً ``config.picker` should be a string (got number)``. مقدار را در `codeart_settings.lua` درست کنید. نوع هر گزینه در [مرجع پیکربندی (انگلیسی)](https://artart222.github.io/CodeArt/configuration/#reference) آمده است.

## آیکون‌ها درست نمایش داده نمی‌شوند

یک Nerd Font نصب کنید (مثلاً JetBrains Mono Nerd Font) و آن را فونت ترمینال قرار دهید.

## کپی و پیست به clipboard سیستم نمی‌رسد (لینوکس)

یک ابزار clipboard نصب کنید: `xclip` یا `xsel` در X11 و `wl-clipboard` در Wayland. روی SSH، ترمینالی با پشتیبانی OSC 52 به کار ببرید.
