# Configuration

Edit **`codeart_settings.lua`** in the config root (next to `init.lua`, e.g. `~/.config/nvim/codeart_settings.lua`).

- It is created from `user_settings.example.lua` on first start and is ignored by git, so `:CodeArtUpdate` never conflicts with it.
- It is deep-merged over the built-in defaults in `lua/codeart/defaults.lua` (`vim.tbl_deep_extend("force", ...)`), so it only needs the values you change. A partial file is fine.
- Nested tables (`disable_plugins`, `config.*`) merge key by key. Lists (`additional_plugins`, `extra_which_keys`) and functions (`config.lsp`, `config.other_configs`) replace the default.
- Do not edit `lua/user_settings.lua` or `lua/codeart/defaults.lua`. The old `lua/user_settings.lua` stays in the repo unchanged until v3.0 only so `git pull` keeps working for people who edited it.

### Coming from CodeArt 2.1 with an edited `lua/user_settings.lua`

On the first start of 2.2, CodeArt notices the edits and asks whether to copy them into `codeart_settings.lua`. Until you answer, your old file keeps being used. If you say no, CodeArt starts from the example and does not ask again; run `:CodeArtMigrateSettings` any time to copy the edits later (an existing `codeart_settings.lua` is backed up first). After migrating, restore the tracked file with `git checkout -- lua/user_settings.lua`.

The examples below use the same `M` table layout as `codeart_settings.lua`.

## Disable plugins

Set flags under `M.disable_plugins`:

```lua
M.disable_plugins = {
  catppuccin = true,  -- disabled
  neo_tree = false,   -- enabled
}
```

`mkdir = true` turns off the built-in autocmd that creates missing parent directories when you save a file (e.g. `:w new/dir/file.lua`). It replaced mkdir.nvim in 2.3, with the same flag and behavior.

`snacks = true` turns off snacks.nvim, which since 2.3 provides zen mode (`<leader>bz`) and buffer zoom (`<leader>bm`) in place of true-zen.nvim, and optional smooth scrolling in place of neoscroll.nvim. Zen is on by default; smooth scrolling is off (`disable_plugins.smooth_scroll = true`). `disable_plugins.truezen` is read as `disable_plugins.snacks`. `disable_plugins.neoscroll` is read as `disable_plugins.smooth_scroll`.

`smooth_scroll = false` turns on snacks.nvim smooth scrolling. Options live under `config.snacks.scroll` (including `hide_cursor`, which is on by default and needs `termguicolors`).

blink.cmp's signature help is on by default (it replaced lsp_signature.nvim in 2.3). `<leader>ls` still shows `vim.lsp.buf.signature_help()`. `<C-k>` toggles the floating signature in insert mode and takes over `i_CTRL-K` digraphs while blink is enabled. The end-of-line parameter hint is also on by default (`disable_plugins.signature_hint = true` turns it off). Options live under `config.blink.signature` and `config.signature_hint` (`prefix`, `inline`, `hl`). `disable_plugins.lsp_signature` is read as `disable_plugins.signature_hint`, and if it was `true` blink signature is also turned off.

Split resizing is built in (it replaced vim-resize in 2.3). The default keys are `<C-Left>`, `<C-Right>`, `<C-Up>` and `<C-Down>` in normal and terminal mode, so `H`, `J`, `K` and `L` are stock Vim motions. On macOS, Ctrl+Left/Right switch Spaces by default; set `config.resize.keys = "shift_hjkl"` to restore the old Shift+h/j/k/l maps. `disable_plugins.resize = true` turns the maps off. `disable_plugins.vim_resize` is read as `disable_plugins.resize`. Options live under `config.resize` (`keys`, `step_h`, `step_v`).

## Plugin options (`M.config`)

Most plugin setups **deep-merge** your table into CodeArt defaults (`vim.tbl_deep_extend("force", ...)`):

- You can override individual nested keys without wiping siblings
- To replace a whole nested section, pass a full table for that section
- For a totally custom plugin setup: disable the plugin and add your own via `additional_plugins`

### Conform (format)

Shipped example enables format-on-save with LSP fallback. Formatters stay opt-in:

```lua
M.config.conform = {
  format_on_save = {
    timeout_ms = 500,
    lsp_fallback = true,
  },
  -- formatters_by_ft = {
  --   lua = { "stylua" },
  --   python = { "black" },
  -- },
}
```

Remove or edit `config.conform` to change or disable format-on-save. Manual format: `<leader>r` (conform + LSP fallback, or LSP only if conform is disabled).

### Lint

Opt-in only (no default linters):

```lua
M.config.lint = {
  linters_by_ft = {
    python = { "flake8" },
    sh = { "shellcheck" },
  },
}
```

### Treesitter parsers

Opt-in only (CodeArt ships **no** default parsers):

```lua
M.config.treesitter = {
  ensure_installed = { "lua", "vim", "python" },
}
```

Or use `:TSInstall <language>` — see [LSP and Treesitter](lsp-treesitter.md).

### LSP

```lua
M.config.lsp = function()
  -- vim.lsp.config("lua_ls", {})
  -- vim.lsp.enable("lua_ls")
end
```

### Colorscheme

```lua
M.config.other_configs = function()
  vim.cmd("colorscheme enfocado")
end
```

Optional themes load via Lazy `colorscheme = "..."` triggers (e.g. `:colorscheme tokyonight`).

Bundled themes: `enfocado` (default), `tokyonight` (+ `-night`, `-storm`, `-moon`, `-day`), `nightfly`, `moonfly`, `nordic`, `onedark` and `catppuccin` (disabled by default). Since 2.3, `nordic` ([nordic.nvim](https://github.com/AlexvZyl/nordic.nvim)) replaces `nord`; `colorscheme nord` still works and loads `nordic` with a one-time notice, and `disable_plugins.nord` is read as `disable_plugins.nordic`.

## Extra plugins

`M.additional_plugins` accepts Lazy.nvim specs (string or table):

```lua
M.additional_plugins = {
  {
    "Mofiqul/vscode.nvim",
    colorscheme = "vscode",
  },
}
```

## Extra which-key maps

which-key **v3** specs via `utils.wk_add`:

```lua
local wk_add = require("utils").wk_add

wk_add({
  { "<leader>ff", ":Telescope find_files<CR>", desc = "Find File" },
}, { mode = "n" }, M.extra_which_keys)
```
