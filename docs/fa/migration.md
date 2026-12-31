# مهاجرت به 3.0 (و 2.x)

CodeArt 2.2 تنظیمات شما را به فایل تازه‌ای می‌برد، 2.3 چند افزونه را با جایگزین‌های کوچک‌تر یا داخلی عوض می‌کند، 2.5 ماژول‌های Lua خود CodeArt را زیر `lua/codeart/` می‌برد، 2.7 گزینه‌های rust-analyzer را به `config.rustaceanvim` منتقل می‌کند، و 2.8 تنظیمات و بسته‌های شما را به پوشهٔ `user/` می‌برد. در سری 2.x تنظیمات قدیمی شما کار می‌کردند: CodeArt آن‌ها را به نام‌های تازه نگاشت می‌کرد و هر جا چیزی تغییر کرده بود یک بار پیام می‌داد. CodeArt 3.0 این لایهٔ سازگاری (`lua/codeart/compat.lua`) را حذف کرده است؛ فایل v2 `user/settings.lua` تا پایان 3.x همچنان در زمان اجرا در حافظه به schema v3 تبدیل می‌شود. فقط کدی که ماژول‌های CodeArt را با نام قدیمی صدا می‌زند در 2.5 به تغییر نیاز دارد. همهٔ جزئیات در [CHANGELOG](https://github.com/artart222/CodeArt/blob/main/CHANGELOG.md) است.

## مهاجرت به 3.0 (طرح v3، ناسازگار) {#migrating-to-30}

CodeArt 3.0 قالب حوزه‌ای **schema v3** (`schema_version = 3`) با پرچم‌های بولین مثبت را پیش‌فرض می‌کند، تعاریف تایپ LuaLS (`lua/codeart/types.lua` و `.luarc.json`) را اضافه می‌کند، اعتبارسنجی کلید (با پیشنهاد اصلاح تایپی) و نوع/مقدار مجاز را در شروع اجرا می‌کند و کدهای قدیمی 2.x را حذف می‌کند:

- **حذف‌شده‌ها:** `lua/user_settings.lua`، `lua/codeart/compat.lua`، انتقال خودکار 2.2–2.7 برای `codeart_settings.lua` و `languages/` و دستورهای `:TZFocus` / `:TZAtaraxis` / `:TZNarrow` / `:TZMinimalist`.
- **تبدیل خودکار:** فایل‌های `user/settings.lua` در قالب v2 تا پایان سری 3.x در زمان اجرا در حافظه به v3 تبدیل می‌شوند و یک بار اعلان نمایش می‌دهند.
- **بازنویسی فایل:** با `:CodeArtMigrateV3` پیش‌نمایش را بدون تغییر فایل ببینید و با `:CodeArtMigrateSettings` فایل قدیمی را در `user/backup/settings-v2-<timestamp>.lua` پشتیبان‌گیری کرده و نسخهٔ تمیز v3 را (با حفظ متن `lsp.setup` و `hooks.after`) بنویسید.

## آمدن از 2.x به 3.0 {#getting-ready-for-30}

2.9 هیچ چیزی را تغییر نداد که لازم باشد برایش کاری کنید، و حذف‌های 3.0 را اعلام کرد: فایل `lua/user_settings.lua` نسخهٔ 2.1، انتقال `codeart_settings.lua` و `languages/` (2.2 تا 2.7) به `user/`، تنظیمات تغییرنام‌یافتهٔ پایین، و `disable_plugins.<name> = false` برای افزونه‌هایی که به‌طور پیش‌فرض خاموش‌اند. نسخهٔ 3.0 این‌ها را حذف کرد. خود `:CodeArtMigrateSettings` ماند و کار تازه‌ای گرفت: در 3.0 فایل v2 `user/settings.lua` را به schema v3 بازنویسی می‌کند. اگر هنوز روی 2.7 یا قدیمی‌تر هستید، پیش از رفتن به 3.0 به 2.9 به‌روز کنید و یک بار Neovim را باز کنید تا فایل‌هایتان تا وقتی آن انتقال هنوز هست به `user/` منتقل شوند. [سیاست پایداری](stability.md) را ببینید.

### پیش‌نمایش تنظیمات در طرح نسخهٔ ۳ (`:CodeArtMigrateV3`) {#preview-v3}

برای دیدن پیش‌نمایش آزمایشی `user/settings.lua` پس از تبدیل به `schema_version = 3`، دستور `:CodeArtMigrateV3` را اجرا کنید. خروجی در یک بافر `nofile` با filetype `lua` باز می‌شود و هیچ فایلی روی دیسک تغییر نمی‌کند. در ابتدای پیش‌نمایش فهرست زیر نمایش داده می‌شود:

- کلیدهای سازگاری حذف‌شدهٔ نسخهٔ 2.3 (به‌همراه جایگزین آن‌ها در v3)،
- کلیدهای ناشناخته یا نگاشت‌نشده، و
- پرچم‌های وارونه‌شدهٔ `disable_plugins.*` (با مشخص‌کردن چهار پرچم با پیش‌فرض وارونه: `catppuccin`، `smooth_scroll`، `better_escape` و `lspsaga`).

اگر تنظیمات شما از قبل روی `schema_version = 3` باشد، پیش‌نمایش این را اعلام می‌کند و نسخهٔ نرمال‌شده را نمایش می‌دهد.

## 2.8: فایل‌های شما به `user/` می‌روند {#28-your-files-move-to-user}

فایل‌های شما حالا در یک پوشهٔ نادیده‌گرفته‌شده توسط git به نام `user/` کنار `init.lua` قرار دارند؛ `lua/` فقط کد خود CodeArt است. **برای بیشتر افراد کاری لازم نیست:** در اولین اجرای 2.8، CodeArt آن‌ها را برای شما منتقل می‌کند و یک بار می‌گوید چه کرده است.

| 2.7 و قدیمی‌تر | 2.8 |
|----------------|-----|
| `codeart_settings.lua` | `user/settings.lua` |
| `codeart_settings.lua.bak`، `.bak-<date>` | `user/backup/` |
| `languages/<name>.lua` | `user/languages/<name>.lua` |
| `additional_plugins` در فایل تنظیمات | هنوز کار می‌کند؛ یا یک مشخصه در هر فایل در `user/plugins/` |
| کلیدها و autocmdها در `config.other_configs` | هنوز کار می‌کند؛ یا `user/keymaps.lua` و `user/autocmds.lua` |

انتقال این‌طور کار می‌کند:

- هر فایل کپی می‌شود، کپی بررسی می‌شود، و فقط بعد از آن اصل فایل به **`user/backup/`** می‌رود. هیچ چیزی در `user/` بازنویسی نمی‌شود، و اجرای دوباره چیزی برای انتقال پیدا نمی‌کند.
- اگر `codeart_settings.lua` یا `languages/` یک symlink باشد (dotfiles)، به لینکی به همان مقصد تبدیل می‌شود، پس dotfiles شما کار می‌کنند.
- اگر هم `codeart_settings.lua` و هم `user/settings.lua` وجود داشته باشند، جدیدتر استفاده می‌شود و دیگری به `user/backup/` می‌رود. بسته‌ای در `languages/` که با نسخهٔ `user/languages/` فرق دارد به `user/backup/languages/` می‌رود. در هر حالت پیامی می‌گیرید.
- اگر انتقال شکست بخورد (مثلاً فایلی به نام `user` سر راه باشد)، نسخهٔ 2.8 دلیلش را می‌گفت و همچنان از فایل‌های قدیمی استفاده می‌کرد؛ می‌توانستید علت را برطرف کنید و `:CodeArtMigrateSettings` را اجرا کنید. CodeArt 3.0 آن انتقال و این کاربرد دستور را حذف کرده است.
- `:checkhealth codeart` نشان می‌دهد چه چیزی منتقل شده و چه فایل قدیمی‌ای باقی مانده است.

بعد:

- اگر تنظیمات شما در کد به مسیرهای قدیمی اشاره می‌کند، مثلاً `dofile(vim.fn.stdpath("config") .. "/languages/x.lua")`، آن را تغییر دهید (پیام CodeArt به آن اشاره می‌کند).
- Dotfiles: به‌جای `codeart_settings.lua` و `languages/`، پوشهٔ `user/` را دنبال کنید.
- برگشتن با `:CodeArtUpdate rollback` به نسخه‌ای پیش از 2.8، `user/settings.lua` و `user/languages/` را برای آن به جاهای قدیمی کپی می‌کند؛ 2.8 دوباره آن‌ها را برمی‌گرداند.

## 2.7: گزینه‌های Rust به `config.rustaceanvim` می‌روند (ناسازگار) {#27-rust-options-move-to-configrustaceanvim-breaking}

فقط کاربران بستهٔ `rust` که گزینه‌های rust_analyzer را در `config.lsp` تنظیم کرده‌اند تحت تأثیرند. بسته حالا از [rustaceanvim](https://github.com/mrcjkb/rustaceanvim) استفاده می‌کند که خودش rust-analyzer را اجرا می‌کند، پس `vim.lsp.config("rust_analyzer", ...)` دیگر اعمال نمی‌شود. تنظیمات را منتقل کنید:

```lua
-- before (2.6)
M.config.lsp = function()
  vim.lsp.config("rust_analyzer", {
    settings = { ["rust-analyzer"] = { cargo = { allFeatures = true } } },
  })
end

-- after (2.7)
M.config.rustaceanvim = {
  server = {
    default_settings = { ["rust-analyzer"] = { cargo = { allFeatures = true } } },
  },
}
```

[بسته‌های زبان](language-packs.md) را ببینید.

## 2.5: ماژول‌ها زیر `lua/codeart/` رفتند (ناسازگار) {#25-modules-moved-under-luacodeart-breaking}

همهٔ کد Lua خود CodeArt حالا زیر `lua/codeart/` است، پس نام‌های عمومی ماژول‌هایش (`utils`، `settings`، `plugins` و ...) دیگر با افزونه‌های دیگر تداخل ندارند. **نام‌های قدیمی حذف شده‌اند**؛ ماژول واسطی وجود ندارد.

| نام قدیمی | نام تازه | فایل |
|-----------|----------|------|
| `require("user_settings")` | `require("codeart.settings")` | تنظیمات ادغام‌شده روی پیش‌فرض‌ها (`lua/codeart/settings.lua`، که `lua/codeart/user_config.lua` پرش می‌کند) |
| `require("utils")` | `require("codeart.utils")` | `lua/utils.lua` ← `lua/codeart/utils.lua` |
| `require("settings")` | `require("codeart.options")` | `lua/settings.lua` ← `lua/codeart/options.lua` (گزینه‌ها و دستورهای ویرایشگر) |
| `require("maps")` | `require("codeart.maps")` | `lua/maps.lua` ← `lua/codeart/maps.lua` |
| `require("theme")` | `require("codeart.theme")` | `lua/theme.lua` ← `lua/codeart/theme.lua` |
| `require("plugins")` | `require("codeart.plugins")` | `lua/plugins.lua` ← `lua/codeart/plugins.lua` (مشخصه‌های lazy.nvim) |
| `require("plugins.<name>")` | `require("codeart.plugins.<name>")` | `lua/plugins/` ← `lua/codeart/plugins/` (مثلاً `codeart.plugins.lsp.utils`) |

چه باید کرد:

- **بیشتر افراد: هیچ.** تنظیمات در `codeart_settings.lua` تغییری نکرده‌اند.
- اگر `codeart_settings.lua` یا یکی از بسته‌های شما در `languages/` یک نام قدیمی را صدا می‌زند، مثلاً `local wk_add = require("utils").wk_add`، آن را به نام تازه تغییر دهید (`require("codeart.utils").wk_add`). تا وقتی این کار را نکنید، CodeArt خطای بارگذاری را با نام تازه‌ای که باید استفاده شود گزارش می‌کند و به پیش‌فرض‌هایش برمی‌گردد.
- در 2.5 تا 2.9، `:CodeArtMigrateSettings` هنگام کپی یک `lua/user_settings.lua` ویرایش‌شدهٔ 2.1 نام‌های قدیمی را در کپی بازنویسی می‌کرد.
- `lua/user_settings.lua` تا وقتی 3.0 حذفش کرد، بدون تغییر و به‌عنوان ورودی همان مهاجرت در مخزن ماند.

## 2.2: فایل تنظیمات تازه {#22-the-new-settings-file}

- تنظیمات حالا در **`codeart_settings.lua`** کنار `init.lua` قرار دارند. git آن را نادیده می‌گیرد و روی `lua/codeart/defaults.lua` ادغام می‌شود، پس فقط مقدارهایی را که تغییر می‌دهید لازم دارد.
- اگر **`lua/user_settings.lua`** را ویرایش کرده بودید، نسخهٔ 2.2 همچنان از آن استفاده می‌کرد و یک بار می‌پرسید که آیا تغییرات را به `codeart_settings.lua` کپی کند. بعداً هم می‌توانستید `:CodeArtMigrateSettings` را اجرا کنید (اول از فایل موجود نسخهٔ پشتیبان گرفته می‌شد).
- بعد از آن مهاجرت، فایل ردیابی‌شده برگردانده می‌شد تا به‌روزرسانی‌ها بی‌دردسر fast-forward شوند:

  ```bash
  git -C ~/.config/nvim checkout -- lua/user_settings.lua
  ```

- `lua/user_settings.lua` تا وقتی 3.0 حذفش کرد بدون تغییر در مخزن ماند. نسخهٔ 3.0 آن را نمی‌خواند.

## 2.3: افزونه‌های جایگزین‌شده {#23-replaced-plugins}

| افزونهٔ حذف‌شده | جایگزین | چه باید کرد |
|-----------------|---------|-------------|
| Comment.nvim + nvim-ts-context-commentstring | `gc`/`gcc` داخلی Neovim، [ts-comments.nvim](https://github.com/folke/ts-comments.nvim) و کلیدهای خود CodeArt: `gco`/`gcO`/`gcA`، `gb`/`gbc` و `<leader>/` | هیچ؛ کلیدها مثل قبل کار می‌کنند |
| mkdir.nvim | autocmd داخلی که پوشه‌های والد ناموجود را هنگام `:w` می‌سازد | هیچ؛ همان پرچم (`mkdir`) |
| nord.nvim | [nordic.nvim](https://github.com/AlexvZyl/nordic.nvim) | `colorscheme nord` هنوز `nordic` را بارگذاری می‌کند (پیام یک‌باره) |
| true-zen.nvim | zen و zoom در [snacks.nvim](https://github.com/folke/snacks.nvim) | `<leader>bm` بزرگ‌نمایی می‌کند، `<leader>bz` حالت zen را روشن/خاموش می‌کند؛ `:TZFocus`، `:TZAtaraxis`، `:TZNarrow` و `:TZMinimalist` در 2.x منسوخ و در 3.0 حذف شدند |
| neoscroll.nvim | scroll در snacks.nvim | همچنان به‌طور پیش‌فرض **خاموش**؛ برای روشن کردن `ui.smooth_scroll = true` را بگذارید (در v2: `disable_plugins.smooth_scroll = false` که در 3.x خودکار تبدیل می‌شود) |
| lsp_signature.nvim | راهنمای امضای blink.cmp + راهنمای داخلی پارامتر در انتهای خط | هیچ؛ `<C-k>` در حالت insert پنجرهٔ امضا را روشن/خاموش می‌کند |
| vim-resize | ماژول داخلی تغییر اندازه با در نظر گرفتن لبه‌ها | کلیدهای پیش‌فرض حالا `<C-Left/Right/Up/Down>` هستند؛ پایین را ببینید |

## تنظیمات تغییرنام‌یافته {#renamed-settings}

| تنظیم قدیمی | تنظیم تازه | توضیح |
|-------------|------------|-------|
| `disable_plugins.nord` | `disable_plugins.nordic` | اگر `true` بود پیام |
| `disable_plugins.truezen` | `disable_plugins.snacks` | اگر `true` بود پیام |
| `config.true_zen` | `config.snacks` | گزینه‌های قدیمی نادیده گرفته می‌شوند (پیام) |
| `disable_plugins.neoscroll` | `disable_plugins.smooth_scroll` | اگر `false` بود پیام (پیمایش نرم روشن بود) |
| `config.neoscroll` | `config.snacks.scroll` | گزینه‌های قدیمی نادیده گرفته می‌شوند (پیام) |
| `disable_plugins.lsp_signature` | `disable_plugins.signature_hint` | اگر `true` بود، پنجرهٔ امضای blink هم خاموش می‌شود (مگر اینکه `config.blink.signature.enabled` را تنظیم کرده باشید) |
| `config.lsp_signature` | `config.blink.signature` (پنجره) و `config.signature_hint` (راهنما) | گزینه‌های قدیمی نادیده گرفته می‌شوند (پیام) |
| `disable_plugins.vim_resize` | `disable_plugins.resize` | اگر `true` بود پیام |
| `disable_plugins.ts_context_commentstring` | `disable_plugins.ts_comments` | `true` افزونهٔ ts-comments.nvim را خاموش می‌کند (پیام) |
| `config.ts_context_commentstring` | `config.ts_comments` | گزینه‌های قدیمی نادیده گرفته می‌شوند (پیام) |
| `config.comment` | (هیچ) | گزینه‌های Comment.nvim دیگر استفاده نمی‌شوند (پیام) |
| `disable_plugins.comment = true` | (همان پرچم، معنای تازه) | کلیدهای اضافی کامنت CodeArt و ts-comments.nvim را خاموش می‌کند؛ `gc`/`gcc` داخلی می‌مانند (پیام) |

در 2.3 تا 2.9، اگر هم نام قدیمی و هم نام تازه را تنظیم می‌کردید، نام تازه برنده بود و هر پیام یک بار نشان داده می‌شد (نشانگرها در `stdpath("state")/codeart/notices/`). CodeArt 3.0 این نام‌های قدیمی را حذف کرده است: نادیده گرفته می‌شوند و فایل v2 آن‌ها را به‌عنوان تنظیم ناشناخته گزارش می‌کند. `:CodeArtMigrateV3` و `:CodeArtMigrateSettings` آن‌ها را همراه با جایگزینشان در v3 فهرست می‌کنند و از نتیجهٔ v3 کنار می‌گذارند، پس اگر به نام قدیمی تکیه داشتید، جایگزین را خودتان تنظیم کنید.

## تغییرات کلیدها {#key-changes-to-know-about}

- **کلیدهای تغییر اندازه.** `H`، `J`، `K` و `L` دوباره حرکت‌های معمول Vim هستند. پنجره‌ها با `<C-Left>`، `<C-Right>`، `<C-Up>` و `<C-Down>` در حالت normal و terminal تغییر اندازه می‌دهند. برای برگرداندن کلیدهای قدیمی Shift+h/j/k/l:

  ```lua
  return {
    schema_version = 3,
    editor = {
      resize = { keys = "shift_hjkl" },
    },
  }
  ```

  (در تنظیمات v2، `config.resize = { keys = "shift_hjkl" }` هنوز در 3.x به‌طور خودکار تبدیل می‌شود.)

- **macOS:** Ctrl+Left و Ctrl+Right به‌طور پیش‌فرض بین Spaceها جابه‌جا می‌شوند، پس ترمینال هرگز آن‌ها را نمی‌بیند. این میان‌برها را در System Settings → Keyboard → Keyboard Shortcuts → Mission Control خاموش کنید، یا از `keys = "shift_hjkl"` استفاده کنید.
- **`<C-k>` در حالت insert** پنجرهٔ امضای blink.cmp را روشن/خاموش می‌کند، که تا وقتی blink.cmp روشن است جای digraphهای `i_CTRL-K` خود Neovim را می‌گیرد.
- **پیمایش نرم** مکان‌نما را هنگام انیمیشن پنهان می‌کند (`plugins.opts.snacks.scroll.hide_cursor` یا در v2 `config.snacks.scroll.hide_cursor`؛ به `termguicolors` نیاز دارد).
- **lspsaga به‌طور پیش‌فرض خاموش است.** `<leader>la`، `<leader>lh`، `<leader>lr`، `<leader>ld` و `<leader>lgj` / `<leader>lgk` از توابع داخلی LSP در Neovim استفاده می‌کنند، و `K`، `grn`، `gra`، `grr`، `gri`، `grt`، `gO`، `]d` / `[d` و `<C-w>d` خود Neovim هم کار می‌کنند ([کلیدهای میانبر](keymaps.md) را ببینید). برای روشن کردن دوبارهٔ lspsaga، `lsp.lspsaga = true` (در v2: `disable_plugins.lspsaga = false` که در 3.x خودکار تبدیل می‌شود) را بگذارید. یک `codeart_settings.lua` که از `lua/user_settings.lua` نسخهٔ 2.1 مهاجرت داده شده، `lspsaga = false` دارد و آن را روشن نگه می‌دارد.

## نسخه‌های قدیمی‌تر {#older-versions}

از 1.x یا نسخه‌های اولیهٔ 2.x می‌آیید؟ این تغییرنام‌ها اعمال می‌شوند:

- `config.null_ls` ← `config.conform` / `config.lint`
- `config.cmp` ← `config.blink`
- `config.nvim_tree` ← `config.neo_tree`
- `disable_plugins.nvim_tree` ← `neo_tree`
- `disable_plugins.null_ls` ← `conform` / `lint`
- `disable_plugins.nvim_cmp` / `cmp_*` ← `blink_cmp`
- `disable_plugins.symbols_outline` ← `outline`

CodeArt 2.1 هم به شاخهٔ `main` در nvim-treesitter رفت و به Neovim 0.12 به بالا و `tree-sitter-cli` نیاز دارد؛ [به‌روزرسانی](update.md) را ببینید.
