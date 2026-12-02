# راه‌اندازی سریع (`:CodeArtSetup`)

دستور `:CodeArtSetup` چند سؤال می‌پرسد و فایل `codeart_settings.lua` را برایتان می‌نویسد. سریع‌ترین راه شروع بعد از نصب همین است:

```bash
git clone https://github.com/artart222/CodeArt ~/.config/nvim
nvim     # سپس :CodeArtSetup را اجرا کنید
```

این دستور فقط وقتی اجرا می‌شود که خودتان صدایش بزنید. تا وقتی `codeart_settings.lua` وجود ندارد یا هنوز همان فایل نمونهٔ دست‌نخورده است، داشبورد پیام *Run :CodeArtSetup to pick your languages, theme and plugins* را نشان می‌دهد.

## سؤال‌ها

سؤال‌ها در همان picker منوهای CodeArt باز می‌شوند (Telescope یا snacks؛ بخش [Picker در پیکربندی](configuration.md) را ببینید). با `Esc` (یا بستن منو) در هر سؤال، راه‌انداز لغو می‌شود و هیچ چیز تغییر نمی‌کند.

| سؤال | چه چیزی را تنظیم می‌کند |
|------|--------------------------|
| **زبان‌ها**: هر بسته را انتخاب کنید تا روشن یا خاموش شود، سپس **Done** | `languages` ([بسته‌های زبان](language-packs.md))؛ بسته‌های خودتان در پوشهٔ `languages/` هم در فهرست هستند |
| **تم**: با حرکت در فهرست، هر تم همان لحظه نمایش داده می‌شود؛ با `Enter` انتخاب کنید | `config.colorscheme`؛ اگر لغو کنید تم قبلی برمی‌گردد |
| **Picker**: Telescope یا picker افزونهٔ snacks | `config.picker` |
| **درخت فایل**: neo-tree یا هیچ | `disable_plugins.neo_tree` |
| **افزونه‌های اختیاری**: هر کدام را انتخاب کنید تا روشن یا خاموش شود، سپس **Done** | `disable_plugins.<name>` برای lspsaga، outline، trouble، toggleterm، gitsigns، fugitive، todo-comments، colorizer، scrollview، اسکرول نرم، better-escape، nvim-dap (همراه nvim-dap-ui)، neotest و overseer؛ گزینهٔ sessions مقدار `config.sessions.enabled` را می‌نویسد و گزینه‌های editing و git، `config.extras.editing` / `config.extras.git` را ([افزونه‌های اختیاری](extras.md)) |
| **قالب‌بندی هنگام ذخیره** | `config.conform.format_on_save` (`{ timeout_ms = 500, lsp_fallback = true }` یا `false`) |

در پایان، فایل `codeart_settings.lua` حاصل در پنجره‌ای کنار سؤال **Write codeart_settings.lua / Cancel** نمایش داده می‌شود، همراه با فهرست کوتاه تغییرات. تا **Write** را انتخاب نکنید چیزی نوشته نمی‌شود. برای اعمال تنظیمات تازه Neovim را دوباره باز کنید؛ تم همان لحظه اعمال می‌شود.

پیش‌نمایش زندهٔ تم به رابط گرافیکی ترمینال نیاز دارد: Telescope و snacks با هر حرکت تم را نشان می‌دهند. در منوهای دیگر `vim.ui.select` تم انتخاب‌شده اعمال می‌شود و بعد می‌پرسد آن را نگه دارد یا نه.

## فایل فعلی شما حفظ می‌شود

اگر `codeart_settings.lua` از قبل وجود داشته باشد، راه‌انداز:

1. از آن یک نسخهٔ پشتیبان با نام **`codeart_settings.lua.bak`** می‌سازد (و `.bak` قبلی را جایگزین می‌کند)؛
2. **فقط کلیدهایی را که مقدارشان عوض شده** تغییر می‌دهد. بقیهٔ فایل دقیقاً همان‌طور می‌ماند: توضیحات، ترتیب، تابع‌های شما (`config.lsp` و `config.other_configs`)، افزونه‌ها و کلیدهای میانبر خودتان؛
3. هر مقدار را همان جایی که نوشته شده ویرایش می‌کند، یا کلید را به جدولی که به آن تعلق دارد اضافه می‌کند.

ویرایش با parser زبان Lua که همراه Neovim است انجام می‌شود، بنابراین هر دو شکل رایج فایل پشتیبانی می‌شوند: `local M = {} ... return M` و `return { ... }`.

### بلوک CodeArtSetup

اگر کلیدی را نشود سر جایش ویرایش کرد (مثلاً وقتی `M.config` با فراخوانی تابعی مثل `vim.tbl_extend(...)` ساخته شده)، راه‌انداز تغییرات را در یک بلوک علامت‌دار بالای فایل می‌نویسد و `return` فایل را طوری تغییر می‌دهد که آن بلوک را ادغام کند:

```lua
-- >>> CodeArtSetup: written by :CodeArtSetup. These values override the rest of this file. >>>
local codeart_setup = {
  config = {
    picker = "snacks",
  },
}
-- <<< CodeArtSetup <<<
local M = {}
M.config = vim.tbl_extend("force", {}, { picker = "telescope" })
return require("codeart.setup").merge(M, codeart_setup)
```

مقدارهای داخل بلوک بر بقیهٔ فایل اولویت دارند. اجرای دوبارهٔ `:CodeArtSetup` همان بلوک را به‌روز می‌کند. برای برگشتن به یک فایل ساده، مقدارها را به جای دلخواه منتقل کنید و بلوک و فراخوانی `merge` را پاک کنید.

اگر فایل خطای نحوی داشته باشد، راه‌انداز بدون نوشتن چیزی متوقف می‌شود؛ اول فایل را درست کنید (`:checkhealth codeart` خطا را نشان می‌دهد).

## تنظیم تم

`config.colorscheme` در نسخهٔ 2.5 اضافه شده و بعد از `config.other_configs` اعمال می‌شود، پس بر `vim.cmd("colorscheme ...")` داخل آن اولویت دارد. اگر آن را تنظیم نکنید، مثل قبل تم را در `other_configs` انتخاب می‌کنید.
