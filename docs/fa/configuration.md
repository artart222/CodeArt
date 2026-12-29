# پیکربندی

هر چه مال شماست در پوشهٔ **`user/`** در ریشهٔ پیکربندی (کنار `init.lua`) قرار دارد؛ `lua/` فقط کد خود CodeArt است. git این پوشه را نادیده می‌گیرد، پس `:CodeArtUpdate` هیچ‌وقت به آن دست نمی‌زند:

| فایل | کارکرد |
|------|--------|
| `user/settings.lua` | تنظیمات شما، که روی پیش‌فرض‌ها ادغام می‌شود (همین صفحه) |
| `user/plugins/*.lua` | مشخصه‌های lazy.nvim که افزونه اضافه می‌کنند یا افزونه‌های همراه را تغییر می‌دهند ([پایین‌تر](#user-plugins)) |
| `user/languages/*.lua` | بسته‌های زبان خودتان، یا جایگزین یک بستهٔ همراه ([بسته‌های زبان](language-packs.md)) |
| `user/keymaps.lua`، `user/autocmds.lua` | کلیدها و autocmdهای شما، بعد از مال CodeArt ([پایین‌تر](#user-keymaps)) |

CodeArt 2.2 تا 2.7 تنظیمات را در `codeart_settings.lua` و بسته‌ها را در `languages/` کنار `init.lua` نگه می‌داشت. نسخهٔ 2.8 در اولین اجرا آن‌ها را به `user/` منتقل کرد، اصل فایل‌ها را در `user/backup/` نگه داشت و یک بار خبر داد؛ بخش [«2.8: فایل‌های شما به `user/` می‌روند»](migration.md#28-your-files-move-to-user) را ببینید. نسخهٔ 3.0 این انتقال خودکار را حذف کرده و `codeart_settings.lua` و `languages/` را نمی‌خواند؛ پس اگر هنوز روی 2.7 یا قدیمی‌تر هستید، پیش از رفتن به 3.0 به 2.9 به‌روز کنید و یک بار Neovim را باز کنید.

تنظیمات شما در فایل **`user/settings.lua`** است (مثلاً `~/.config/nvim/user/settings.lua`). دستور `:CodeArtConfig` این فایل را باز می‌کند و اگر وجود نداشته باشد، آن را از روی فایل نمونه می‌سازد. دستور **`:CodeArtSetup`** انتخاب‌های رایج (زبان‌ها، تم، picker، درخت فایل، افزونه‌های اختیاری و قالب‌بندی هنگام ذخیره) را برایتان می‌نویسد؛ صفحهٔ [راه‌اندازی سریع](setup.md) را ببینید.

- این فایل در اولین اجرا از روی `user_settings.example.lua` ساخته می‌شود و git آن را نادیده می‌گیرد؛ بنابراین `:CodeArtUpdate` هیچ‌وقت با آن تداخل ندارد.
- محتوای آن روی تنظیمات پیش‌فرض (`lua/codeart/defaults.lua`) ادغام می‌شود، پس فقط مقدارهایی را بنویسید که می‌خواهید عوض شوند. فایل ناقص هم مشکلی ندارد.
- جدول‌های تودرتو (`disable_plugins` و `config.*`) کلید به کلید ادغام می‌شوند. فهرست‌ها (`additional_plugins` و `extra_which_keys`) و تابع‌ها (`config.lsp` و `config.other_configs`) جای مقدار پیش‌فرض را می‌گیرند.
- اگر کلیدی را بنویسید که CodeArt نمی‌شناسد، بعد از اجرا هشداری می‌بینید که آن را نام می‌برد و برای غلط‌های تایپی پیشنهاد «منظورتان این بود؟» می‌دهد.
- برای استفاده از توابع کمکی CodeArt در این فایل، آن‌ها را با نام `codeart.` فراخوانی کنید، مثلاً `require("codeart.utils")`. نام‌های قدیمی (`utils`، `user_settings`، `plugins.…`) در نسخهٔ 2.5 حذف شده‌اند؛ صفحهٔ [عیب‌یابی](troubleshooting.md) را ببینید.
- فایل `lua/codeart/defaults.lua` را ویرایش نکنید. فایل قدیمی 2.1 یعنی `lua/user_settings.lua` در نسخهٔ 3.0 حذف شده است.

یک نمونهٔ کوتاه:

```lua
local M = {}

M.disable_plugins = {
  catppuccin = false, -- تم‌های Catppuccin را فعال می‌کند
}

M.config = {
  picker = "snacks", -- یا "telescope" (پیش‌فرض)
  other_configs = function()
    vim.cmd("colorscheme tokyonight")
  end,
}

return M
```

## طرح نسخهٔ ۳ (`schema_version = 3`، پیش‌فرض در 3.0) {#schema-v3}

از CodeArt 3.0، قالب جدید v3 با گروه‌بندی حوزه‌ای و پرچم‌های بولین مثبت در `lua/codeart/defaults.lua` و `user_settings.example.lua` پیش‌فرض است. با قرار دادن `---@type codeart.Settings` بالای `return { ... }` تکمیل خودکار LuaLS/EmmyLuaLs فعال می‌شود (`lua/codeart/types.lua` و `.luarc.json`). فایل‌های قدیمی v2 در زمان اجرا به‌طور خودکار در حافظه به v3 تبدیل می‌شوند و یک بار اعلان نمایش می‌دهند:

```lua
return {
  schema_version = 3,
  plugins = { backend = "lazy" }, -- یا "vim_pack" (آزمایشی)
  ui = { picker = "snacks", colorscheme = "tokyonight" },
  editor = { autoread = true, better_escape = true },
  extras = { editing = true }, -- بولین کوتاه یا جدول { enabled = true, flash = false }
}
```

برای پیش‌نمایش تبدیل تنظیمات به schema v3 بدون تغییر فایل، `:CodeArtMigrateV3` را اجرا کنید. برای بازنویسی `user/settings.lua` در قالب v3 پس از ذخیرهٔ نسخهٔ پشتیبان زمان‌دار در `user/backup/` از `:CodeArtMigrateSettings` استفاده کنید.

در تنظیمات v2، گزینهٔ `config.autoread` (پیش‌فرض `true`) بارگذاری خودکار فایل‌های تغییریافته روی دیسک را کنترل می‌کند (file watcher سیستمی در Neovim 0.13+ و fallback با `checktime` روی 0.12) و `config.plugins_backend` (پیش‌فرض `"lazy"` یا `"vim_pack"` آزمایشی) موتور مدیریت افزونه را انتخاب می‌کند. ببینید: [موتور مدیریت افزونه](plugins.md#plugin-backend).

## خاموش و روشن کردن افزونه‌ها

پرچم‌های `M.disable_plugins` یک افزونه یا قابلیت داخلی را خاموش (`true`) یا روشن (`false`) می‌کنند:

```lua
M.disable_plugins = {
  neo_tree = true,       -- درخت فایل خاموش
  lspsaga = false,       -- lspsaga.nvim روشن (از 2.3 به‌طور پیش‌فرض خاموش است)
  smooth_scroll = false, -- اسکرول نرم snacks.nvim روشن (پیش‌فرض خاموش)
}
```

چند نکته:

- **lspsaga** از نسخهٔ 2.3 به‌طور پیش‌فرض خاموش است، چون رابط LSP داخلی Neovim (`K`، `grn`، `gra`، `grr` و ...) کار آن را انجام می‌دهد. کلیدهای `<leader>la`، `<leader>lh`، `<leader>lr`، `<leader>ld` و `<leader>lgj`/`<leader>lgk` با توابع داخلی `vim.lsp.buf` و `vim.diagnostic` کار می‌کنند. با `lspsaga = false` دوباره روشن می‌شود.
- **catppuccin** به‌طور پیش‌فرض خاموش است؛ با `catppuccin = false` روشنش کنید.
- **snacks** حالت تمرکز (`<leader>bz`)، بزرگ‌نمایی بافر (`<leader>bm`) و اسکرول نرم را فراهم می‌کند. `snacks = true` همهٔ این‌ها را خاموش می‌کند.

- **neotest** (اجرای تست‌ها، `<leader>T`) به‌طور پیش‌فرض روشن است؛ `neotest = true` خاموشش می‌کند. صفحهٔ [اجرای تست‌ها](testing.md).
- **overseer** (اجرا و ساخت پروژه، `<leader>R`) به‌طور پیش‌فرض روشن است و با اولین استفاده بارگذاری می‌شود؛ `overseer = true` خاموشش می‌کند. صفحهٔ [اجرا و ساخت پروژه](running.md).
- **schemastore** (schemaهای JSON برای jsonls، فقط با بستهٔ `web`) به‌طور پیش‌فرض روشن است؛ `schemastore = true` خاموشش می‌کند.
- **flash**، **treesitter_textobjects**، **grug_far**، **diffview**، **jupytext**، **molten** و **quarto** فقط وقتی extra مربوطشان روشن باشد نصب می‌شوند؛ `true` فقط همان یکی را حذف می‌کند. صفحهٔ [افزونه‌های اختیاری](extras.md).
- **lsp_file_operations**: تغییر نام یا جابه‌جایی فایل در neo-tree به سرور زبان خبر داده می‌شود تا importها به‌روز شوند. `lsp_file_operations = true` خاموشش می‌کند.

فهرست کامل پرچم‌ها در [مرجع پیکربندی (انگلیسی)](https://artart222.github.io/CodeArt/configuration/#mdisable_plugins) آمده است.

## گزینه‌های افزونه‌ها (`M.config`)

بیشتر افزونه‌ها جدول شما را با تنظیمات پیش‌فرض CodeArt ادغام می‌کنند؛ پس می‌توانید فقط یک کلید تودرتو را عوض کنید و بقیه سر جایشان می‌مانند. برای یک تنظیم کاملاً سفارشی، افزونه را خاموش کنید و نسخهٔ خودتان را با `additional_plugins` اضافه کنید.

### Picker (جست‌وجوگر)

کلیدهای جست‌وجو (`<leader>f…`)، کلیدهای تاریخچه/شاخه/وضعیت git، انتخاب‌گرهای تم، فهرست diagnostics و دکمه‌های داشبورد همه از picker انتخاب‌شده در `config.picker` استفاده می‌کنند:

```lua
M.config.picker = "snacks" -- یا "telescope" (پیش‌فرض)
```

- `"telescope"`: همان telescope.nvim همیشگی. گزینه‌ها در `config.telescope`.
- `"snacks"`: picker افزونهٔ [snacks.nvim](https://github.com/folke/snacks.nvim). در این حالت telescope.nvim و دو افزونهٔ جانبی‌اش بارگذاری نمی‌شوند. گزینه‌ها در `config.snacks.picker`.

منوهای `vim.ui.select` (مثل code actionهای LSP) هم در حالت `"snacks"` از picker افزونهٔ snacks استفاده می‌کنند؛ با `config.snacks.picker.ui_select = false` منوی داخلی Neovim می‌ماند. هر مقدار دیگر، یا `"snacks"` وقتی snacks خاموش است، هشدار می‌دهد و Telescope را به کار می‌برد. `:checkhealth codeart` picker فعال را نشان می‌دهد.

### قالب‌بندی (Conform)

تنظیمات پیش‌فرض، قالب‌بندی هنگام ذخیره را با LSP به‌عنوان جایگزین روشن می‌کنند. خود ابزارهای قالب‌بندی را باید انتخاب کنید:

```lua
M.config.conform = {
  formatters_by_ft = {
    lua = { "stylua" },
    python = { "black" },
  },
}
```

قالب‌بندی دستی: `<leader>r`.

### Lint

به‌طور پیش‌فرض هیچ linterی تنظیم نشده است:

```lua
M.config.lint = {
  linters_by_ft = {
    python = { "flake8" },
    sh = { "shellcheck" },
  },
}
```

### Parserهای Treesitter

CodeArt هیچ parser پیش‌فرضی نصب نمی‌کند. یا با `:TSInstall <language>` نصب کنید، یا:

```lua
M.config.treesitter = {
  ensure_installed = { "lua", "vim", "python" },
}
```

### LSP

سرورها را با `:LspInstall <server>` نصب کنید و در صورت نیاز این‌جا تنظیمشان کنید:

```lua
M.config.lsp = function()
  -- vim.lsp.config("lua_ls", {})
  -- vim.lsp.enable("lua_ls")
end
```

### Inlay hint و code lens

هر دو به‌طور پیش‌فرض برای سرورهایی که پشتیبانی می‌کنند روشن‌اند. `<leader>lH` نمایش inlay hintها (نوع‌ها و نام پارامترها داخل کد) و `<leader>lC` نمایش code lens را در بافر فعلی روشن یا خاموش می‌کند؛ `<leader>lc` code lens خط فعلی را اجرا می‌کند. برای خاموش کردن همیشگی:

```lua
M.config = {
  inlay_hints = { enabled = false },
  code_lens = { enabled = false },
}
```

### فایل‌های بزرگ

فایلی بزرگ‌تر از ۱٫۵ مگابایت، یا با خط‌هایی که میانگینشان از ۱۰۰۰ نویسه بیشتر است، با خاموش بودن سرور زبان، Tree-sitter، fold، راهنمای تورفتگی، پررنگ‌کردن جفت‌های مطابق و تکمیل خودکار باز می‌شود (`bigfile` در snacks.nvim) و یک اعلان نام فایل را نشان می‌دهد. جزئیات در [فایل‌های بزرگ](lsp-treesitter.md#big-files).

```lua
M.config = {
  bigfile = { enabled = false },     -- هیچ‌وقت امکانات را خاموش نکن
  -- bigfile = { notify = false },   -- بدون اعلان
  -- bigfile = { size = 5 * 1024 * 1024, line_length = 2000 },
}
```

### چند مکان‌نما (multicursor) {#multicursor}

به‌طور پیش‌فرض خاموش است. با روشن بودنش (Neovim 0.13 یا بالاتر) `<C-n>` کلمهٔ زیر مکان‌نما را انتخاب می‌کند و در حالت Visual یک مکان‌نما در تطابق بعدی می‌گذارد، و `<A-n>` روی همهٔ تطابق‌ها مکان‌نما می‌گذارد؛ مثل Ctrl+D و Ctrl+Shift+L در VS Code. از multicursor داخلی Neovim استفاده می‌کند، پس افزونه‌ای لازم نیست. کارهایی که بعد از آن می‌شود کرد در [چند مکان‌نما](keymaps.md#multicursor) آمده است.

```lua
M.config = {
  multicursor = { enabled = true },
  -- multicursor = { enabled = true, keys = { next = "<A-d>", all = "<A-l>" } },
  -- multicursor = { enabled = true, keys = { all = false } },  -- یکی از کلیدها را تعریف نکن
  -- multicursor = { enabled = true, statusline = false },  -- بدون شمارندهٔ مکان‌نما در نوار وضعیت
  -- multicursor = { enabled = true, statusline_icon = "MC" },  -- متن ساده به‌جای آیکون Nerd Font
}
```

تا وقتی دو مکان‌نما یا بیشتر هست، نوار وضعیت (lualine) تعدادشان را نشان می‌دهد، مثلاً «󰗧 3»: مکان‌نماهای اضافه به‌علاوهٔ مکان‌نمایی که خودتان جابه‌جا می‌کنید. با پاک‌کردنشان با `<C-l>` یا، در حالت Normal، با `<Esc>` ناپدید می‌شود. `statusline = false` آن را خاموش می‌کند و `statusline_icon` آیکون را عوض می‌کند (`"MC"` به Nerd Font نیاز ندارد و `""` فقط عدد را نشان می‌دهد). اگر نوار وضعیت خودتان را دارید، `require("codeart.multicursor").statusline()` را صدا بزنید: متن را برمی‌گرداند، یا رشتهٔ خالی وقتی چیزی برای نمایش نیست.

`<C-d>` استفاده نشده چون در Vim نیم‌صفحه اسکرول می‌کند. کلیدهای Alt لازم دارند ترمینال شما Alt را بفرستد (در macOS گزینهٔ «Use Option as Meta key» را در Terminal.app روشن کنید، یا کلید Option را در iTerm2 روی «Esc+» بگذارید). در Neovim 0.12 چیزی تعریف نمی‌شود و `:checkhealth codeart` می‌گوید Neovim 0.13 لازم است.

### جلسه‌ها (sessions)

جلسه‌ها به‌طور پیش‌فرض خاموش‌اند. با روشن کردنشان، CodeArt هنگام خروج فایل‌ها، پنجره‌ها و تب‌های باز را برای پوشهٔ کاری ذخیره می‌کند (فقط وقتی فایلی باز باشد) و از [resession.nvim](https://github.com/stevearc/resession.nvim) استفاده می‌کند. جلسه هیچ‌وقت خودبه‌خود بارگذاری نمی‌شود: `nvim` همچنان داشبورد را باز می‌کند و هر وقت خواستید جلسه را بارگذاری می‌کنید.

```lua
M.config = {
  sessions = { enabled = true },
}
```

| کلید | دستور | کارکرد |
|------|-------|--------|
| `<leader>sl` | `:CodeArtSession load` | بارگذاری جلسهٔ این پوشه |
| `<leader>ss` | `:CodeArtSession save` | ذخیرهٔ همین حالا |
| `<leader>sp` | `:CodeArtSession pick` | انتخاب از بین همهٔ جلسه‌های ذخیره‌شده |
| `<leader>sd` | `:CodeArtSession delete` | حذف جلسهٔ این پوشه |

تنظیمات resession.nvim در `config.resession` قرار می‌گیرد. `:CodeArtSetup` هم می‌تواند جلسه‌ها را روشن کند.

### پروژه‌ها

با `<leader>fp` یا `:CodeArtProjects` فهرست پروژه‌های اخیرتان باز می‌شود: ریشهٔ git فایل‌هایی که اخیراً باز کرده‌اید و پوشه‌هایی که جلسهٔ ذخیره‌شده دارند. با انتخاب یک پروژه، CodeArt به آن پوشه می‌رود و اگر جلسه‌ها روشن باشند و آن پوشه جلسه داشته باشد، جلسه‌اش را بار می‌کند؛ وگرنه جست‌وجوی فایل را در همان پوشه باز می‌کند. این فهرست با همان picker شما (`config.picker`) باز می‌شود و افزونهٔ دیگری لازم ندارد.

### اجرا و ساخت پروژه

`<leader>R` و `:CodeArtRun` / `:CodeArtBuild` کارهای پروژهٔ شما (targetهای Makefile، اسکریپت‌های `package.json`، Cargo، Go، Just، mise و `.vscode/tasks.json`) را با [overseer.nvim](https://github.com/stevearc/overseer.nvim) اجرا می‌کنند. گزینه‌های overseer در `config.overseer` قرار می‌گیرند. صفحهٔ [اجرا و ساخت پروژه](running.md).

### افزونه‌های اختیاری (extras)

گروه‌هایی از افزونه‌ها که همه به‌طور پیش‌فرض خاموش‌اند:

```lua
M.config = {
  extras = {
    editing = true, -- flash روی s / S، text objectهای treesitter، grug-far روی <leader>fr
    git = true,     -- diffview-plus: <leader>gD، <leader>gH، <leader>gX
    notebooks = true, -- jupytext، molten، quarto: اجرای نوت‌بوک‌های Jupyter (<leader>j)
    android = true, -- تسک‌های Gradle، دستگاه‌ها، logcat و شبیه‌ساز (<leader>A)
  },
}
```

کلیدها و روش حذف یک افزونه از گروه در صفحهٔ [افزونه‌های اختیاری](extras.md) آمده است.

### تم

تمی که با `:colorscheme` انتخاب می‌کنید فقط تا بستن Neovim می‌ماند. برای ثابت کردنش (این کار را `:CodeArtSetup` هم انجام می‌دهد):

```lua
M.config.colorscheme = "nordic"
```

`config.colorscheme` (از نسخهٔ 2.5) بعد از `config.other_configs` اعمال می‌شود. اگر آن را تنظیم نکنید، مثل قبل می‌توانید تم را در `other_configs` انتخاب کنید:

```lua
M.config.other_configs = function()
  vim.cmd("colorscheme nordic")
end
```

تم‌های همراه: `enfocado` (پیش‌فرض)، `tokyonight`، `nightfly`، `moonfly`، `nordic`، `onedark` و `catppuccin` (خاموش). جزئیات بیشتر در [صفحهٔ تم‌ها](themes.md).

<a id="user-plugins"></a>

## افزونه‌های شما (`user/plugins/`)

هر فایل در `user/plugins/` یک مشخصهٔ lazy.nvim یا فهرستی از آن‌ها برمی‌گرداند. فایل‌ها به ترتیب نام و بعد از افزونه‌های CodeArt بارگذاری می‌شوند، پس مشخصه‌ای برای یک افزونهٔ همراه، آن را تغییر می‌دهد (lazy.nvim مشخصه‌های هم‌نام را ادغام می‌کند):

```lua
-- user/plugins/kanagawa.lua: یک افزونهٔ تازه
return { "rebelot/kanagawa.nvim", lazy = false, priority = 1000 }
```

```lua
-- user/plugins/overrides.lua: تغییر افزونه‌های همراه
return {
  { "folke/flash.nvim", enabled = false },
  { "stevearc/conform.nvim", opts = { notify_on_error = false } },
}
```

`opts` روی گزینه‌های CodeArt ادغام می‌شود، اما یک تابع `config` جای تابع CodeArt را می‌گیرد. برای خاموش کردن یک افزونهٔ همراه، `disable_plugins` در `user/settings.lua` هم کار می‌کند. فایلی که خطا دارد یا چیزی جز مشخصه برمی‌گرداند نادیده گرفته می‌شود و پیامی آن را نام می‌برد.

`M.additional_plugins` در `user/settings.lua` هم هنوز کار می‌کند:

```lua
M.additional_plugins = {
  { "rebelot/kanagawa.nvim", colorscheme = "kanagawa" },
}
```

<a id="user-keymaps"></a>

## کلیدها و autocmdهای شما

`user/keymaps.lua` و بعد `user/autocmds.lua` در پایان شروع اجرا می‌شوند، بعد از کلیدها، افزونه‌ها و تم CodeArt، پس کلیدی که اینجا تعریف کنید جای کلید CodeArt را می‌گیرد:

```lua
-- user/keymaps.lua
vim.keymap.set("n", "<C-s>", "<Cmd>w<CR>", { desc = "Save" })
```

```lua
-- user/autocmds.lua
vim.api.nvim_create_autocmd("FileType", {
  pattern = "markdown",
  callback = function() vim.opt_local.spell = true end,
})
```

خطای این فایل‌ها شروع را متوقف نمی‌کند؛ پیامی نشان داده می‌شود و `:checkhealth codeart` هم آن را گزارش می‌دهد.

### انتخاب‌گر فایل شناور با Yazi {#yazi-floating-picker}

CodeArt از قبل افزونهٔ [snacks.nvim](https://github.com/folke/snacks.nvim) را همراه دارد، پس می‌توانید [Yazi](https://yazi-rs.github.io/) را بدون افزونهٔ اضافه به‌صورت یک پنجرهٔ شناور انتخاب فایل اجرا کنید (نیاز به وجود `yazi` در `PATH` دارد و `disable_plugins.snacks` نباید `true` باشد):

```lua
-- user/keymaps.lua
vim.keymap.set("n", "<leader>fy", function()
  local chooser = vim.fn.tempname()
  local file = vim.api.nvim_buf_get_name(0)
  local target = file ~= "" and file or vim.fn.getcwd()
  require("snacks").terminal.open({ "yazi", "--chooser-file", chooser, target }, {
    win = {
      position = "float",
      width = 0.9,
      height = 0.9,
      border = "rounded",
      on_close = function()
        vim.schedule(function()
          if vim.fn.filereadable(chooser) == 1 then
            local chosen = vim.fn.readfile(chooser)
            vim.fn.delete(chooser)
            for _, path in ipairs(chosen) do
              if path ~= "" then
                vim.cmd.edit(vim.fn.fnameescape(path))
              end
            end
          end
        end)
      end,
    },
  })
end, { desc = "Yazi file picker" })
```

با زدن Enter در Yazi، مسیر فایل یا فایل‌های انتخاب‌شده در `--chooser-file` نوشته می‌شود و پس از بسته شدن پنجرهٔ شناور در Neovim باز می‌شوند.

## کلیدهای اضافه در which-key

```lua
local wk_add = require("codeart.utils").wk_add

wk_add({
  { "<leader>ff", ":Telescope find_files<CR>", desc = "Find File" },
}, { mode = "n" }, M.extra_which_keys)
```

## دستورها

| دستور | کارکرد |
|-------|--------|
| `:CodeArtSetup` | پرسیدن زبان‌ها، تم (با پیش‌نمایش زنده)، picker، درخت فایل، افزونه‌های اختیاری و قالب‌بندی هنگام ذخیره، و نوشتن `user/settings.lua` بعد از تأیید شما (فایل قبلی به‌صورت `.bak` می‌ماند). صفحهٔ [راه‌اندازی سریع](setup.md) |
| `:CodeArtUpdate` | `git fetch` و fast-forward پوشهٔ پیکربندی، سپس نصب نسخه‌های `lazy-lock.json`، به‌روزرسانی ابزارهای Mason و `:TSUpdate`، و نمایش خلاصه. اگر فایل‌های ردیابی‌شده تغییر محلی داشته باشند متوقف می‌شود. صفحهٔ [به‌روزرسانی](update.md) |
| `:CodeArtUpdate check` | نمایش آنچه به‌روزرسانی می‌آورد (نسخه، commitها، خطوط BREAKING) بدون هیچ تغییری |
| `:CodeArtUpdate stash` | به‌روزرسانی با وجود تغییرات محلی: تغییرات ذخیره و بعد برگردانده می‌شوند |
| `:CodeArtUpdate rollback` | برگشت به نسخه‌ای که پیش از یکی از سه به‌روزرسانی آخر داشتید (با تأیید شما) |
| `:checkhealth codeart` | بررسی نسخهٔ Neovim، فایل تنظیمات (کلیدهای ناشناخته و نوع اشتباه مقدارها)، runtimeهای لازم برای بسته‌های زبان، ابزارهای خارجی، clipboard و Nerd Font، با دستور نصب مخصوص سیستم شما. صفحهٔ [عیب‌یابی](troubleshooting.md) |
| `:CodeArtConfig` | باز کردن `user/settings.lua` (و ساختنش از فایل نمونه اگر وجود نداشته باشد) |
| `:CodeArtMigrateV3` | پیش‌نمایش `user/settings.lua` پس از تبدیل به schema v3 در یک بافر فقط‌خواندنی (چیزی نوشته نمی‌شود) |
| `:CodeArtMigrateSettings` | بازنویسی `user/settings.lua` نسخهٔ v2 به schema v3، پس از ذخیرهٔ نسخهٔ پشتیبان زمان‌دار در `user/backup/` |
| `:CodeArtTransparent` | شفاف کردن پس‌زمینه تا پس‌زمینهٔ ترمینال دیده شود |
| `:CodeArtRun` | اجرای یک کار پروژه (`last`، `pick`، `build`، `list`، `quickfix`، `stop`؛ بدون آرگومان: آخرین کار یا انتخاب یکی). صفحهٔ [اجرا و ساخت پروژه](running.md) |
| `:CodeArtBuild` | اجرای کار build پروژه |
| `:CodeArtRazorSetup` | نصب یا به‌روزرسانی roslyn-language-server به شکل ابزار .NET برای Razor و Blazor، در پس‌زمینه، و بررسی نسخه‌اش. فقط با `language_packs.csharp.razor = true`. صفحهٔ [C# و .NET](language-packs.md#csharp) |
| `:CodeArtTest` | اجرای تست‌ها با neotest (`nearest`، `file`، `project`، `last`، `debug`، `summary`، `output`، `panel`، `watch`، `stop`). صفحهٔ [اجرای تست‌ها](testing.md) |
| `:CodeArtProjects` | انتخاب یک پروژهٔ اخیر: رفتن به پوشه‌اش و بار کردن جلسه یا جست‌وجوی فایل |
| `:CodeArtSession` | جلسهٔ پوشهٔ فعلی (`load`، `save`، `pick`، `delete`)؛ فقط وقتی `config.sessions.enabled` روشن باشد |

فهرست کامل گزینه‌ها و مقدارهای پیش‌فرضشان در [مرجع پیکربندی (انگلیسی)](https://artart222.github.io/CodeArt/configuration/#reference) است.
