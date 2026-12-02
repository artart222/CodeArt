# تم‌ها

CodeArt هفت افزونهٔ رنگ‌بندی (colorscheme) همراه دارد. Enfocado پیش‌فرض است؛ بقیه اولین باری که به آن‌ها جابه‌جا می‌شوید بارگذاری می‌شوند، پس هزینه‌ای در شروع ندارند.

| تم | نام‌های colorscheme | پرچم در `disable_plugins` |
|----|---------------------|------|
| [Enfocado](https://github.com/artart222/nvim-enfocado) | `enfocado` (پیش‌فرض) | `nvim_enfocado` |
| [Tokyonight](https://github.com/folke/tokyonight.nvim) | `tokyonight`، `tokyonight-night`، `tokyonight-storm`، `tokyonight-moon`، `tokyonight-day` | `tokyonight` |
| [Nightfly](https://github.com/bluz71/vim-nightfly-guicolors) | `nightfly` | `nightfly` |
| [Moonfly](https://github.com/bluz71/vim-moonfly-colors) | `moonfly` | `moonfly` |
| [Nordic](https://github.com/AlexvZyl/nordic.nvim) | `nordic` (`nord` هنوز کار می‌کند و `nordic` را بارگذاری می‌کند) | `nordic` |
| [Onedark](https://github.com/navarasu/onedark.nvim) | `onedark` | `onedark` |
| [Catppuccin](https://github.com/catppuccin/nvim) | `catppuccin`، `catppuccin-latte`، `-frappe`، `-macchiato`، `-mocha` (به‌طور پیش‌فرض خاموش) | `catppuccin` |

[vscode.nvim](https://github.com/Mofiqul/vscode.nvim) (`colorscheme vscode`) هم از طریق فهرست پیش‌فرض `additional_plugins` نصب می‌شود.

## امتحان یک تم {#try-a-theme}

| کلیدها | کار |
|--------|-----|
| `<leader>cp` | انتخاب colorscheme با پیش‌نمایش زنده |
| `<leader>cf` | انتخاب colorscheme (بدون پیش‌نمایش) |
| `<leader>co` | چرخیدن بین سبک‌های Onedark (dark، darker، cool، deep، warm، warmer، light) |
| `<leader>cc` | Catppuccin (فقط وقتی روشن باشد) |

یا `:colorscheme <name>` را اجرا کنید. انتخابگرها بسته به `config.picker` از Telescope یا انتخابگر snacks.nvim استفاده می‌کنند.

## پیش‌فرض کردن آن {#make-it-the-default}

تمی که با `:colorscheme` انتخاب می‌شود تا وقتی Neovim را ببندید می‌ماند. برای نگه داشتنش، آن را در `user/settings.lua` تنظیم کنید (`:CodeArtConfig` آن را باز می‌کند):

```lua
M.config = {
  other_configs = function()
    vim.cmd("colorscheme nordic")
  end,
}
```

`other_configs` آخر از همه اجرا می‌شود، بعد از اینکه همه چیز بارگذاری شد.

## Catppuccin {#catppuccin}

Catppuccin به‌طور پیش‌فرض خاموش است. روشنش کنید، Neovim را دوباره باز کنید و یک طعم (flavor) انتخاب کنید:

```lua
M.disable_plugins = {
  catppuccin = false,
}
```

## گزینه‌های تم {#theme-options}

هر تم همراه یک جدول گزینه دارد که روی تنظیمات CodeArt برای آن ادغام می‌شود، مثلاً `config.tokyonight`، `config.onedark` یا `config.catppuccin` (مرجع [پیکربندی](configuration.md) را ببینید). Onedark با سبک `deep` شروع می‌شود.

## پس‌زمینهٔ شفاف {#transparent-background}

`:CodeArtTransparent` پس‌زمینهٔ ویرایشگر، پنجره‌های شناور، ستون‌های علامت و fold، نوار زبانه‌ها و پنجره‌های افزونه‌ها را پاک می‌کند تا پس‌زمینهٔ ترمینال شما (یا شفافیت آن) دیده شود. رنگ‌های متن تم را نگه می‌دارد و نوار وضعیت را به lualine می‌سپارد. بعد از انتخاب colorscheme اجرایش کنید، یا آن را به `other_configs` اضافه کنید:

```lua
M.config = {
  other_configs = function()
    vim.cmd("colorscheme tokyonight")
    vim.cmd("CodeArtTransparent")
  end,
}
```

## افزودن تم دیگر {#add-another-theme}

آن را با `additional_plugins` اضافه کنید و یک محرک `colorscheme` به آن بدهید تا وقتی به آن جابه‌جا می‌شوید بارگذاری شود:

```lua
M.additional_plugins = {
  { "rebelot/kanagawa.nvim", colorscheme = "kanagawa" },
}
```

تم همراهی را که هیچ‌وقت استفاده نمی‌کنید با پرچم `disable_plugins` آن حذف کنید (مثلاً `nightfly = true`).

## تصویرها {#screenshots}

| | |
|---|---|
| ![Enfocado](https://raw.githubusercontent.com/artart222/CodeArt/main/docs/assets/screenshots/dashboard.png) | ![Tokyonight](https://raw.githubusercontent.com/artart222/CodeArt/main/docs/assets/screenshots/picker-telescope.png) |
| Enfocado (پیش‌فرض) | Tokyonight |
| ![Onedark](https://raw.githubusercontent.com/artart222/CodeArt/main/docs/assets/screenshots/picker-snacks.png) | ![Nordic](https://raw.githubusercontent.com/artart222/CodeArt/main/docs/assets/screenshots/file-tree.png) |
| Onedark | Nordic |
