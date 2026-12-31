# افزونه‌ها

افزونه‌های CodeArt در `lua/codeart/plugins.lua` تعریف شده‌اند، با [lazy.nvim](https://github.com/folke/lazy.nvim) مدیریت می‌شوند و هر جا ممکن باشد با تأخیر بارگذاری می‌شوند. نسخه‌هایشان در `lazy-lock.json` ثابت شده است. هر کدام را می‌توان با پرچم ستون آخر خاموش کرد (آن را زیر `M.disable_plugins` روی `true` بگذارید؛ [پیکربندی](configuration.md) را ببینید).

## رابط کاربری {#ui}

| افزونه | کاربرد | پرچم |
|--------|--------|------|
| [dashboard-nvim](https://github.com/nvimdev/dashboard-nvim) | صفحهٔ شروع | `dashboard` |
| [neo-tree.nvim](https://github.com/nvim-neo-tree/neo-tree.nvim) | درخت فایل‌ها | `neo_tree` |
| [bufferline.nvim](https://github.com/akinsho/bufferline.nvim) | زبانه‌های بافر | `nvim_bufferline` |
| [lualine.nvim](https://github.com/nvim-lualine/lualine.nvim) | نوار وضعیت | `lualine` |
| [which-key.nvim](https://github.com/folke/which-key.nvim) | راهنمای کلیدها | `which_key` |
| [indent-blankline.nvim](https://github.com/lukas-reineke/indent-blankline.nvim) | خطوط راهنمای تورفتگی | `indent_blankline` |
| [nvim-scrollview](https://github.com/dstein64/nvim-scrollview) | نوار پیمایش | `scrollview` |
| [nvim-web-devicons](https://github.com/nvim-tree/nvim-web-devicons) | آیکون فایل‌ها | `nvim_web_devicons` |
| [nvim-colorizer.lua](https://github.com/NvChad/nvim-colorizer.lua) | پیش‌نمایش کدهای رنگ | `nvim_colorizer` |
| [snacks.nvim](https://github.com/folke/snacks.nvim) | حالت Zen، بزرگ‌نمایی بافر، پیمایش نرم اختیاری، و انتخابگر با `config.picker = "snacks"` | `snacks` (پیمایش: `smooth_scroll`، به‌طور پیش‌فرض خاموش) |
| [todo-comments.nvim](https://github.com/folke/todo-comments.nvim) | برجسته کردن و فهرست کامنت‌های TODO | `todo_comments` |

## پیدا کردن {#finding-things}

| افزونه | کاربرد | پرچم |
|--------|--------|------|
| [telescope.nvim](https://github.com/nvim-telescope/telescope.nvim) | جست‌وجوی فازی (`config.picker` پیش‌فرض؛ با `"snacks"` بارگذاری نمی‌شود) | `telescope` |
| [telescope-fzf-native.nvim](https://github.com/nvim-telescope/telescope-fzf-native.nvim) | مرتب‌سازی سریع‌تر برای Telescope | `telescope_fzf_native` |
| [telescope_find_directories](https://github.com/artart222/telescope_find_directories) | پیدا کردن پوشه‌ها (`<leader>fd`) | `telescope_find_directories` |

## LSP، تکمیل، قالب‌بندی {#lsp-completion-formatting}

| افزونه | کاربرد | پرچم |
|--------|--------|------|
| [nvim-lspconfig](https://github.com/neovim/nvim-lspconfig) | پیکربندی سرورها | `nvim_lspconfig` |
| [mason.nvim](https://github.com/mason-org/mason.nvim) | نصب سرورها، قالب‌بندها، linterها و دیباگرها | `mason` |
| [mason-lspconfig.nvim](https://github.com/mason-org/mason-lspconfig.nvim) | `:LspInstall`، روشن کردن سرورهای نصب‌شده | `mason_lspconfig` |
| [blink.cmp](https://github.com/saghen/blink.cmp) | تکمیل خودکار و راهنمای امضا | `blink_cmp` |
| [LuaSnip](https://github.com/L3MON4D3/LuaSnip) | موتور snippet | `luasnip` |
| [friendly-snippets](https://github.com/rafamadriz/friendly-snippets) | مجموعهٔ snippetها | `friendly_snippets` |
| [lspsaga.nvim](https://github.com/nvimdev/lspsaga.nvim) | رابط LSP (code action، hover، تغییر نام)؛ از 2.3 به‌طور پیش‌فرض خاموش | `lspsaga` (پیش‌فرض `true`) |
| [outline.nvim](https://github.com/hedyhli/outline.nvim) | نمای کلی نمادها | `outline` |
| [trouble.nvim](https://github.com/folke/trouble.nvim) | فهرست diagnostics | `trouble` |
| [conform.nvim](https://github.com/stevearc/conform.nvim) | قالب‌بندی | `conform` |
| [nvim-lint](https://github.com/mfussenegger/nvim-lint) | Lint | `lint` |
| [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter) (`main`) | رنگ‌آمیزی نحوی و تورفتگی | `treesitter` |
| [nvim-lsp-file-operations](https://github.com/antosha417/nvim-lsp-file-operations) | تغییر نام فایل در neo-tree، importها را از طریق LSP به‌روز می‌کند | `lsp_file_operations` |
| [rustaceanvim](https://github.com/mrcjkb/rustaceanvim) | اجرای rust-analyzer، `:RustLsp` (فقط با بستهٔ `rust`) | بستهٔ `rust` |
| [SchemaStore.nvim](https://github.com/b0o/SchemaStore.nvim) | schemaهای JSON برای jsonls (`package.json`، `tsconfig.json` و ...)؛ وقتی jsonls شروع می‌شود بارگذاری می‌شود (فقط با بستهٔ `web`) | `schemastore` (با بستهٔ `web`) |

## ویرایش {#editing}

| افزونه | کاربرد | پرچم |
|--------|--------|------|
| [ts-comments.nvim](https://github.com/folke/ts-comments.nvim) | رشته‌های کامنت آگاه از Treesitter | `ts_comments` |
| [nvim-surround](https://github.com/kylechui/nvim-surround) | افزودن، تغییر و حذف پرانتزها و نقل‌قول‌های دور متن | `surround` |
| [nvim-autopairs](https://github.com/windwp/nvim-autopairs) | بستن خودکار پرانتز و نقل‌قول | `autopairs` |
| [nvim-ts-autotag](https://github.com/windwp/nvim-ts-autotag) | بستن و تغییر نام خودکار تگ‌های HTML/JSX | `nvim_ts_autotag` |
| [vim-matchup](https://github.com/andymass/vim-matchup) | تطبیق بهتر `%` | `vim_matchup` |
| [flash.nvim](https://github.com/folke/flash.nvim) | پرش با `s` / `S` (`f`، `t` و `/` بدون تغییر)؛ [افزونهٔ اختیاری](extras.md) ویرایش، به‌طور پیش‌فرض خاموش | `config.extras.editing`، سپس `flash` |
| [nvim-treesitter-textobjects](https://github.com/nvim-treesitter/nvim-treesitter-textobjects) (`main`) | text objectها و حرکت‌های تابع، کلاس و پارامتر؛ افزونهٔ اختیاری ویرایش | `config.extras.editing`، سپس `treesitter_textobjects` |
| [grug-far.nvim](https://github.com/MagicDuck/grug-far.nvim) | جست‌وجو و جایگزینی در پروژه (`<leader>fr`)؛ افزونهٔ اختیاری ویرایش | `config.extras.editing`، سپس `grug_far` |
| [xmap.nvim](https://github.com/ivantokar/xmap.nvim) | مینی‌مپ کد کنار پنجره (`<leader>Mm`)؛ [افزونهٔ اختیاری](extras.md) مینی‌مپ، به‌طور پیش‌فرض خاموش | `config.extras.minimap`، سپس `xmap` |
| [VimTeX](https://github.com/NvimTeX/vimtex) | جست‌وجوی SyncTeX، پنهان‌سازی، text objectها، کامپایل و نمایش برای LaTeX، کنار texlab؛ [افزونهٔ اختیاری](extras.md#vimtex-extra) VimTeX، به‌طور پیش‌فرض خاموش | `extras.vimtex`، سپس `extras.vimtex.vimtex` |
| [herald.nvim](https://github.com/lesnik2u/herald.nvim) | برچسب شناور نام فایل در هر پنجره؛ [افزونهٔ اختیاری](extras.md#herald-extra) herald، به‌طور پیش‌فرض خاموش | `extras.herald`، سپس `extras.herald.herald` |
| [better-escape.nvim](https://github.com/max397574/better-escape.nvim) | خروج از حالت insert با دو کلید پشت هم مثل `jk` (پیش‌فرض‌های خود افزونه؛ در CodeArt به‌طور پیش‌فرض خاموش) | `better_escape` |

## هوش مصنوعی {#ai}

| افزونه | کاربرد | پرچم |
|--------|--------|------|
| [codecompanion.nvim](https://github.com/olimorris/codecompanion.nvim) | گفت‌وگو با LLM (`<leader>aa`) و ویرایش درون‌خطی (`<leader>ai`)؛ [افزونهٔ اختیاری](extras.md) AI، به‌طور پیش‌فرض خاموش ([هوش مصنوعی](ai.md) را ببینید) | `config.extras.ai`، سپس `codecompanion` |

## نوت‌بوک‌ها {#notebooks}

| افزونه | کاربرد | پرچم |
|--------|--------|------|
| [jupytext.nvim](https://github.com/GCBallesteros/jupytext.nvim) | باز کردن و ذخیرهٔ فایل‌های `.ipynb` به‌صورت متن؛ [افزونهٔ اختیاری](extras.md) نوت‌بوک‌ها، به‌طور پیش‌فرض خاموش ([نوت‌بوک‌ها](notebooks.md) را ببینید) | `config.extras.notebooks`، سپس `jupytext` |
| [molten-nvim](https://github.com/benlubas/molten-nvim) | اجرای سلول‌ها در یک kernel جوپیتر با خروجی زیر سلول (`<leader>j`)؛ افزونهٔ اختیاری نوت‌بوک‌ها | `config.extras.notebooks`، سپس `molten` |
| [quarto-nvim](https://github.com/quarto-dev/quarto-nvim) | سلول‌های Quarto و Markdown؛ افزونهٔ اختیاری نوت‌بوک‌ها | `config.extras.notebooks`، سپس `quarto` |
| [otter.nvim](https://github.com/jmbuhr/otter.nvim) | LSP، تکمیل و diagnostic داخل سلول‌های کد (وابستگی quarto-nvim)؛ افزونهٔ اختیاری نوت‌بوک‌ها | `config.extras.notebooks`، سپس `quarto` |

## Git و ترمینال {#git-and-terminal}

| افزونه | کاربرد | پرچم |
|--------|--------|------|
| [gitsigns.nvim](https://github.com/lewis6991/gitsigns.nvim) | علامت‌های git، hunkها، blame | `gitsigns` |
| [vim-fugitive](https://github.com/tpope/vim-fugitive) | دستورهای git | `fugitive` |
| [diffview-plus.nvim](https://github.com/dlyongemallo/diffview-plus.nvim) | diff مخزن، تاریخچهٔ فایل و نمای merge (`<leader>gD`، `<leader>gH`)؛ [افزونهٔ اختیاری](extras.md) git، به‌طور پیش‌فرض خاموش | `config.extras.git`، سپس `diffview` |
| [toggleterm.nvim](https://github.com/akinsho/toggleterm.nvim) | پنجره‌های ترمینال | `toggleterm` |

## دیباگ {#debugging}

| افزونه | کاربرد | پرچم |
|--------|--------|------|
| [nvim-dap](https://github.com/mfussenegger/nvim-dap) | کلاینت Debug Adapter Protocol | `nvim_dap` |
| [nvim-dap-ui](https://github.com/rcarriga/nvim-dap-ui) | رابط دیباگر (پیش‌فرض) | `nvim_dap_ui` |
| [nvim-dap-view](https://github.com/igorlfs/nvim-dap-view) | رابط دیباگر به‌جای nvim-dap-ui، با `config.debug.ui = "dap-view"` | `nvim_dap_ui` |
| [mason-nvim-dap.nvim](https://github.com/jay-babu/mason-nvim-dap.nvim) | نصب debug adapterها با Mason | `mason_nvim_dap` |

## تست، اجرا و نشست‌ها {#testing-running-and-sessions}

| افزونه | کاربرد | پرچم |
|--------|--------|------|
| [overseer.nvim](https://github.com/stevearc/overseer.nvim) | اجرا و ساخت کارهای پروژه (`<leader>R`، `:CodeArtRun`، `:CodeArtBuild`؛ [اجرا و ساخت پروژه](running.md) را ببینید) | `overseer` |
| [neotest](https://github.com/nvim-neotest/neotest) | اجرا و دیباگ تست‌ها (`<leader>T`، [اجرای تست‌ها](testing.md) را ببینید) | `neotest` |
| [neotest-plenary](https://github.com/nvim-neotest/neotest-plenary)، [neotest-python](https://github.com/nvim-neotest/neotest-python)، [neotest-golang](https://github.com/fredrikaverpil/neotest-golang)، [neotest-jest](https://github.com/nvim-neotest/neotest-jest)، [neotest-vitest](https://github.com/marilari88/neotest-vitest)، [neotest-ctest](https://github.com/orjangj/neotest-ctest)، [neotest-java](https://github.com/rcasia/neotest-java)، [neotest-kotlin](https://github.com/ajmal-amirzad/neotest-kotlin)، [neotest-vstest](https://github.com/Nsidorenco/neotest-vstest) | adapterهای تست، فقط با بستهٔ زبانشان نصب می‌شوند | بستهٔ زبان و `neotest` |
| [resession.nvim](https://github.com/stevearc/resession.nvim) | نشست برای هر پوشه، هنگام خروج ذخیره و به‌صورت دستی بارگذاری می‌شود | `config.sessions.enabled` (به‌طور پیش‌فرض خاموش) |

## تم‌ها {#themes}

| افزونه | نام‌های colorscheme | پرچم |
|--------|---------------------|------|
| [nvim-enfocado](https://github.com/artart222/nvim-enfocado) | `enfocado` (پیش‌فرض) | `nvim_enfocado` |
| [tokyonight.nvim](https://github.com/folke/tokyonight.nvim) | `tokyonight`، `tokyonight-night`، `-storm`، `-moon`، `-day` | `tokyonight` |
| [vim-nightfly-guicolors](https://github.com/bluz71/vim-nightfly-guicolors) | `nightfly` | `nightfly` |
| [vim-moonfly-colors](https://github.com/bluz71/vim-moonfly-colors) | `moonfly` | `moonfly` |
| [nordic.nvim](https://github.com/AlexvZyl/nordic.nvim) | `nordic` (`nord` هنوز کار می‌کند) | `nordic` |
| [onedark.nvim](https://github.com/navarasu/onedark.nvim) | `onedark` | `onedark` |
| [catppuccin](https://github.com/catppuccin/nvim) | `catppuccin` و طعم‌هایش (به‌طور پیش‌فرض خاموش) | `catppuccin` |

`M.additional_plugins` به‌طور پیش‌فرض [vscode.nvim](https://github.com/Mofiqul/vscode.nvim) (`colorscheme vscode`) را اضافه می‌کند؛ برای حذفش آن را `{}` بگذارید.

## کتابخانه‌ها {#libraries}

[plenary.nvim](https://github.com/nvim-lua/plenary.nvim) (پرچم `plenary`)، [nui.nvim](https://github.com/MunifTanjim/nui.nvim) (برای neo-tree) و [nvim-nio](https://github.com/nvim-neotest/nvim-nio) (برای nvim-dap-ui) به‌عنوان وابستگی نصب می‌شوند.

## داخلی (بدون افزونه) {#built-in-no-plugin}

| قابلیت | پرچم |
|--------|------|
| کلیدهای کامنت `gco`، `gcO`، `gcA`، کامنت بلوکی `gb`/`gbc`، `<leader>/` (علاوه بر `gc`/`gcc` خود Neovim) | `comment` |
| ساختن پوشه‌های والد ناموجود هنگام ذخیره | `mkdir` |
| راهنمای پارامتر فعال LSP در انتهای خط | `signature_hint` |
| تغییر اندازهٔ پنجره‌ها با در نظر گرفتن لبه‌ها (`<C-arrows>`) | `resize` |

## موتور مدیریت افزونه (آزمایشی `vim.pack`) {#plugin-backend}

`lazy.nvim` همچنان مدیر پیش‌فرض افزونه‌ها است (`lazy-lock.json`). روی Neovim 0.12+ می‌توانید موتور داخلی `vim.pack` را به‌صورت اختیاری امتحان کنید:

- `config.plugins_backend = "vim_pack"` (یا `plugins.backend = "vim_pack"` در `schema_version = 3`)، یا
- `CODEART_PLUGINS_BACKEND=vim_pack nvim`.

نکته‌ها:

- فایل‌های `lazy-lock.json` و `nvim-pack-lock.json` کاملاً مستقل هستند؛ تغییر موتور هیچ‌کدام را بازنویسی نمی‌کند.
- آداپتور CodeArt (`lua/codeart/pkg/vim_pack.lua`) موارد `enabled = false` را حذف می‌کند، `dependencies` را مرتب می‌کند، `build` را به `PackChanged` وصل می‌کند و برای `cmd`، `ft`، `event` و `keys` بارگذاری تنبل سبک می‌سازد.
- فیلدهای مخصوص lazy.nvim (`cond`، `priority`، `version` و ادغام specها) یک هشدار تولید می‌کنند و در `:checkhealth codeart` فهرست می‌شوند.

### دستورالعمل‌های اختیاری {#recipes}

- **رابط شناور برای `vim.pack` ([pack-ui.nvim](https://github.com/jtprogru/pack-ui.nvim)):** هنگام امتحان کردن `plugins.backend = "vim_pack"` در `user/plugins/pack-ui.lua` اضافه کنید:

```lua
return {
  "jtprogru/pack-ui.nvim",
  cmd = { "PackUI" },
  opts = {},
}
```

- **انتخاب‌گر جست‌وجوپذیر اسنیپت ([snippet-picker.nvim](https://github.com/jo4086/snippet-picker.nvim)):** پیش‌نمایش و درج اسنیپت‌های LuaSnip / friendly-snippets (به‌ویژه همراه `config.picker = "snacks"`):

```lua
return {
  "jo4086/snippet-picker.nvim",
  dependencies = { "L3MON4D3/LuaSnip" },
  cmd = { "SnippetPicker" },
  opts = {},
}
```
