# آمدن از یک پیکربندی دیگر

CodeArt یک پیکربندی کامل است که clone می‌کنید، نه یک الگوی شروع که fork کنید: هیچ‌وقت فایل‌های خودش را ویرایش نمی‌کنید. هر چیزی که تغییر می‌دهید در **فایل تنظیمات شما** قرار می‌گیرد که `:CodeArtConfig` بازش می‌کند (و `:CodeArtSetup` با چند سؤال پرش می‌کند). گیت آن را نادیده می‌گیرد، پس `:CodeArtUpdate` هیچ‌وقت به آن دست نمی‌زند. افزونه‌ها مثل بیشتر پیکربندی‌های زیر با lazy.nvim مدیریت می‌شوند، پس specهایی که از قبل دارید بدون تغییر کار می‌کنند.

اول CodeArt را کنار پیکربندی فعلی‌تان نصب کنید و بدون دست زدن به چیزی امتحانش کنید (صفحهٔ [نصب](installation.md)، بخش «امتحان CodeArt در کنار پیکربندی فعلی»).

## LunarVim

LunarVim از نسخهٔ 1.4 هیچ انتشار تازه‌ای نداشته و از ۲۰۲۵ تقریباً هیچ commitی نداشته، برای همین خیلی‌ها در حال مهاجرت‌اند. CodeArt نزدیک‌ترین گزینه است: یک فایل تنظیمات به‌جای `config.lua`، افزونه‌ها روی lazy.nvim، و language serverها، formatterها و debuggerها که با Mason برایتان نصب می‌شوند.

| LunarVim (`~/.config/lvim/config.lua`) | CodeArt (فایل تنظیمات شما) |
|----------------------------------------|------------------------------|
| `lvim.plugins = { ... }` | `M.additional_plugins = { ... }` (همان specهای lazy.nvim) |
| `lvim.colorscheme = "tokyonight"` | `M.config.colorscheme = "tokyonight"` |
| `lvim.builtin.<plugin>.active = false` | `M.disable_plugins.<plugin> = true` (نام‌ها در صفحهٔ [پیکربندی](configuration.md)) |
| `lvim.format_on_save.enabled = true` | به‌طور پیش‌فرض روشن است: `M.config.conform.format_on_save` |
| `lvim.lsp.installer.setup.ensure_installed`، `lvim.builtin.treesitter.ensure_installed` | `M.languages = { "python", "go", ... }`: هر [بستهٔ زبان](language-packs.md) server، formatter، linter، parserها و debugger خودش را نصب می‌کند |
| `require("lvim.lsp.null-ls.formatters").setup({ ... })` | `M.config.conform = { formatters_by_ft = { ... } }` (conform.nvim جای null-ls را گرفته) |
| `require("lvim.lsp.null-ls.linters").setup({ ... })` | `M.config.lint = { linters_by_ft = { ... } }` (nvim-lint) |
| `lvim.keys.normal_mode["<C-s>"] = ":w<CR>"` | `vim.keymap.set("n", "<C-s>", "<Cmd>w<CR>")` در `M.config.other_configs` |
| `lvim.builtin.which_key.mappings["P"] = { ... }` | `wk_add({ { "<leader>P", ... } }, ..., M.extra_which_keys)` (specهای which-key v3، بخش «کلیدهای اضافه در which-key» در صفحهٔ [پیکربندی](configuration.md)) |
| `lvim.builtin.<plugin>.<option>` | `M.config.<plugin> = { ... }` که در setup همان افزونه ادغام می‌شود |
| `:LvimUpdate` | `:CodeArtUpdate` (افزونه‌ها، ابزارهای Mason و parserها را هم به‌روز می‌کند؛ `:CodeArtUpdate rollback` برمی‌گرداند) |
| `:LvimInfo` | `:checkhealth codeart` |

تفاوت‌ها:

- **کلید leader** در هر دو `Space` است. بیشتر گروه‌ها نزدیک‌اند: `<leader>f` جست‌وجو، `<leader>g` گیت، `<leader>l` LSP، `<leader>d` دیباگ، `<leader>p` افزونه‌ها. ترمینال `<leader>t` است، تست‌ها `<leader>T` و اجرا و ساخت `<leader>R`. فهرست کامل در [کلیدهای میانبر](keymaps.md) است.
- **تکمیل خودکار** blink.cmp است نه nvim-cmp. **درخت فایل** neo-tree است نه nvim-tree. **قالب‌بندی** با conform.nvim و **lint** با nvim-lint است، نه null-ls.
- **اجرای کد:** LunarVim چیزی برای این نداشت. CodeArt کارهای Makefile، npm، Cargo، Go و VS Code را با `<leader>R` اجرا می‌کند ([اجرا و ساخت پروژه](running.md)).
- **افزونه‌هایی** که شاید دستی اضافه کرده بودید (flash، text objectها، جست‌وجو و جایگزینی در پروژه، diffview) هر کدام با یک کلید روشن می‌شوند ([افزونه‌های اختیاری](extras.md)).

## LazyVim

| LazyVim | CodeArt |
|---------|---------|
| `lua/plugins/*.lua` (specهای شما) | `M.additional_plugins`؛ specها همان‌اند |
| `:LazyExtras` (`lang.python`، `lang.go`، ...) | `M.languages` (بسته‌های زبان) |
| `editor.flash` (پیش‌فرض روشن)، `editor.grug-far`، `coding.mini-surround` | `config.extras.editing` (flash فقط روی `s` / `S`، grug-far روی `<leader>fr`)؛ nvim-surround از قبل هست |
| `<leader>gg` برای lazygit | `<leader>tl` |
| `lua/config/options.lua`، `keymaps.lua`، `autocmds.lua` | `M.config.other_configs` (تابعی که بعد از بارگذاری CodeArt اجرا می‌شود) |
| `opts = function(_, opts) ... end` برای تغییر یک افزونهٔ همراه | `M.config.<plugin> = { ... }` |

LazyVim flash، بهبودهای `f`/`t` و خیلی از extraها را به‌طور پیش‌فرض روشن می‌کند. CodeArt کلیدهای اصلی Vim را دست نمی‌زند مگر این‌که یک extra را روشن کنید.

## AstroNvim

| AstroNvim | CodeArt |
|-----------|---------|
| بسته‌های زبان AstroCommunity | `M.languages` |
| `git/diffview-plus-nvim` در AstroCommunity | `config.extras.git` (همان افزونه) |
| `mappings` در `astrocore` | `wk_add` در `M.extra_which_keys`، یا `vim.keymap.set` در `other_configs` |
| `lua/plugins/*.lua` | `M.additional_plugins` |
| `colorscheme` در `astroui` | `M.config.colorscheme` |

## NvChad

| NvChad | CodeArt |
|--------|---------|
| `base46.theme` در `chadrc.lua` | `M.config.colorscheme` (`<leader>cp` پیش‌نمایششان را نشان می‌دهد) |
| `lua/plugins/init.lua` | `M.additional_plugins` |
| `lua/mappings.lua` | `wk_add` یا `vim.keymap.set` در `other_configs` |
| `lua/configs/lspconfig.lua` | بسته‌های زبان، یا `M.config.lsp` برای serverی که هیچ بسته‌ای ندارد |

## kickstart.nvim

kickstart یک `init.lua` است که مال خودتان است و ویرایشش می‌کنید. در CodeArt همان عادت‌ها را بدون fork نگه می‌دارید: افزونه‌هایی که به `require("lazy").setup({ ... })` در kickstart اضافه کرده بودید را در `M.additional_plugins` بگذارید، خط‌های `vim.opt` و کلیدهایتان را در `M.config.other_configs`، و serverهای `servers = { ... }` می‌شوند `M.languages`. Telescope، which-key، gitsigns، conform، blink.cmp و Treesitter از قبل تنظیم شده‌اند.

## VS Code

| VS Code | CodeArt |
|---------|---------|
| Ctrl+D (انتخاب تطابق بعدی) | `config.multicursor = { enabled = true }`: `<C-n>` کلمه را انتخاب می‌کند و دوباره زدنش در Visual تطابق بعدی را می‌آورد (Neovim 0.13 یا بالاتر، [چند مکان‌نما](keymaps.md#چند-مکان‌نما-multicursor)) |
| Ctrl+Shift+L (انتخاب همهٔ تطابق‌ها) | `<A-n>` با همان تنظیم |
| Ctrl+P / Ctrl+Shift+F | `<leader>ff` / `<leader>fw` |
| `.vscode/launch.json` | همان‌طور که هست خوانده می‌شود، [دیباگ](debugging.md#launch-json) را ببینید |

Neovim 0.13 خودش multicursor داخلی دارد (`Q` یک مکان‌نما اضافه می‌کند، `zq{motion}` چندتا، `:help multicursor`)، پس افزونه‌ای لازم نیست. `<C-d>` همان اسکرول نیم‌صفحهٔ Vim می‌ماند.
