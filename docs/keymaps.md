# Key maps

Leader is **Space** (`<leader>`). Press Space and wait for [which-key](https://github.com/folke/which-key.nvim) to list groups.

The tables below come from `lua/maps.lua`, `lua/plugins/which-key.lua`, `lua/codeart/comment.lua`, `lua/codeart/resize.lua` and `lua/plugins/blink.lua`. Most maps only exist while the related plugin is enabled.

## General

| Keys | Mode | Action |
|------|------|--------|
| `<A-h>` / `<A-j>` / `<A-k>` / `<A-l>` | Normal, Terminal | Move to the split on the left / below / above / right |
| `<Tab>` / `<S-Tab>` | Normal | Next / previous buffer (bufferline) |
| `<Tab>` / `<S-Tab>` | Visual | Indent / unindent the selection and keep it selected |
| `J` / `K` | Visual | Move the selected lines down / up |
| `p` | Visual | Paste over the selection without yanking the replaced text |
| `<Esc>` | Terminal | Leave terminal mode |
| `<C-t>` | Normal, Insert | Toggle the terminal (ToggleTerm) |

## Window resize

Built in (`lua/codeart/resize.lua`, replaced vim-resize in 2.3). The maps are edge-aware: the key moves the split border in the direction of the arrow.

| Keys | Mode | Action |
|------|------|--------|
| `<C-Left>` / `<C-Right>` | Normal, Terminal | Resize horizontally (`config.resize.step_h`, default 3 columns) |
| `<C-Up>` / `<C-Down>` | Normal, Terminal | Resize vertically (`config.resize.step_v`, default 1 line) |

Set `config.resize.keys = "shift_hjkl"` to use the pre-2.3 `H`/`J`/`K`/`L` maps instead (this overrides those stock Vim motions). On macOS, Ctrl+Left/Right switch Spaces by default; turn that off in System Settings → Keyboard → Keyboard Shortcuts → Mission Control, or use `shift_hjkl`. `disable_plugins.resize = true` removes the maps; `:call ResizeLeft(3)` (and `Right`/`Up`/`Down`) keep working.

## Completion and signature help

[blink.cmp](https://github.com/saghen/blink.cmp) in insert mode:

| Keys | Action |
|------|--------|
| `<C-Space>` | Show the menu / toggle documentation |
| `<CR>` | Accept the selected item |
| `<Tab>` / `<S-Tab>` | Next / previous item, or jump through snippet fields |
| `<C-e>` | Close the menu |
| `<C-d>` / `<C-f>` | Scroll the documentation |
| `<C-k>` | Toggle the signature help window (takes over `i_CTRL-K` digraphs while blink.cmp is enabled) |

The end-of-line parameter hint (`config.signature_hint`) has no keys; it appears while you type a call's arguments.

## Leader maps

| Keys | Group |
|------|--------|
| `<leader>b` | Buffer |
| `<leader>f` | Find (Telescope, or snacks with `config.picker = "snacks"`) |
| `<leader>g` | Git |
| `<leader>l` | LSP |
| `<leader>n` | Neo-tree |
| `<leader>t` | Terminal (ToggleTerm) |
| `<leader>d` | Debugging (DAP) |
| `<leader>c` | Colorscheme |
| `<leader>p` | Plugin manager (lazy.nvim) |
| `<leader>r` | Format (conform + LSP fallback, or LSP if conform is disabled) |
| `<leader>/` | Toggle comment (line, or selection in visual mode) |
| `<leader>?` | which-key buffer maps help |

### Buffer

| Keys | Action |
|------|--------|
| `<leader>bn` | New buffer |
| `<leader>bC` | Close the current buffer (`:bdelete!`) |
| `<leader>bc` | Pick a buffer to close (bufferline) |
| `<leader>bh` / `<leader>bl` | Move the buffer left / right in the bufferline |
| `<leader>be` | Clear search highlights |
| `<leader>bm` | Maximize / zoom the current buffer (snacks.nvim) |
| `<leader>bz` | Zen mode (snacks.nvim) |

### Find

These, the git pickers, the colorscheme pickers and the diagnostics fallback open Telescope, or the snacks.nvim picker with `config.picker = "snacks"` (see [Configuration](configuration.md#picker)).

| Keys | Action |
|------|--------|
| `<leader>ff` | Files |
| `<leader>fd` | Directories |
| `<leader>fo` | Recent (old) files |
| `<leader>fw` | Live grep (word) |
| `<leader>fb` | Buffers |
| `<leader>fh` | Help tags |
| `<leader>fB` | Marks (bookmarks) |

### Git

| Keys | Action |
|------|--------|
| `<leader>gc` / `<leader>gC` | Commit history / commits of the current buffer (picker) |
| `<leader>gb` | Branches (picker) |
| `<leader>gs` | Status with diff (picker) |
| `<leader>gj` / `<leader>gk` | Next / previous hunk (gitsigns) |
| `<leader>gp` | Preview hunk |
| `<leader>gS` / `<leader>gu` | Stage hunk / undo stage hunk |
| `<leader>gr` / `<leader>gR` | Reset hunk / reset buffer |
| `<leader>gd` | Diff this file |
| `<leader>gl` | Blame the current line |

### LSP

| Keys | Action |
|------|--------|
| `<leader>la` | Code action |
| `<leader>lh` | Hover documentation |
| `<leader>lr` | Rename |
| `<leader>ls` | Signature help (`vim.lsp.buf.signature_help()`) |
| `<leader>ld` | Diagnostics for the current line |
| `<leader>lgj` / `<leader>lgk` | Next / previous diagnostic |
| `<leader>lgd` / `<leader>lgD` | Go to definition / declaration |
| `<leader>lgi` / `<leader>lgt` | Go to implementation / type definition |
| `<leader>llr` | References |
| `<leader>lld` | Diagnostics in the location list |
| `<leader>llD` | Diagnostics in Trouble (or the picker if Trouble is disabled) |
| `<leader>lo` | Symbol outline (outline.nvim) |
| `<leader>lwa` / `<leader>lwr` / `<leader>lwl` | Add / remove / list workspace folders |
| `<leader>lI` | Open Mason |
| `<leader>li` | LSP info (`:checkhealth vim.lsp`) |

Code action, hover, rename, line diagnostics and diagnostic jumps use Neovim's built-in functions (`vim.lsp.buf.*`, `vim.diagnostic.*`). Code actions show in the picker's menu with `config.picker = "snacks"` (see [Configuration](configuration.md#picker)).

#### Neovim's own LSP keys

Neovim 0.12 maps these by itself when a language server attaches, and CodeArt keeps them:

| Keys | Action |
|------|--------|
| `K` | Hover documentation |
| `grn` | Rename |
| `gra` | Code action (normal and visual mode) |
| `grr` | References |
| `gri` | Go to implementation |
| `grt` | Go to type definition |
| `gO` | Document symbols |
| `]d` / `[d` | Next / previous diagnostic |
| `<C-w>d` | Diagnostics for the cursor position in a float |

See `:help lsp-defaults` and `:help diagnostic-defaults`.

#### lspsaga (optional)

lspsaga.nvim is off by default since 2.3. To turn it back on, set this in `codeart_settings.lua` and restart:

```lua
M.disable_plugins = {
  lspsaga = false,
}
```

Then `<leader>la`, `<leader>lh`, `<leader>lr`, `<leader>ld` and `<leader>lgj` / `<leader>lgk` use lspsaga's code action, hover, rename, line diagnostics and diagnostic jumps again. Options go in `config.lspsaga`.

### Neo-tree

| Keys | Action |
|------|--------|
| `<leader>nt` | Toggle the file tree |
| `<leader>nf` | Focus the file tree |
| `<leader>ne` | Reveal the current file |

Inside neo-tree, `<C-h>` toggles hidden files.

### Terminal

| Keys | Action |
|------|--------|
| `<leader>tf` / `<leader>th` / `<leader>tv` | Floating / horizontal / vertical terminal |
| `<leader>tn`, `<leader>tp`, `<leader>tl`, `<leader>tr`, `<leader>tH`, `<leader>tN` | Node, Python, LazyGit, Ranger, htop, ncdu (each only if that program is installed) |

### Colorscheme

| Keys | Action |
|------|--------|
| `<leader>cf` | Pick a colorscheme (picker) |
| `<leader>cp` | Pick a colorscheme with live preview |
| `<leader>co` | Cycle the Onedark style |
| `<leader>cc` | Catppuccin (when enabled) |

### Plugin manager

| Keys | Action |
|------|--------|
| `<leader>ps` / `<leader>pu` / `<leader>pi` | `:Lazy sync` / `update` / `install` |
| `<leader>pc` / `<leader>pr` | `:Lazy check` / `clean` |
| `<leader>ph` / `<leader>pl` / `<leader>pp` / `<leader>pd` | lazy.nvim home / log / profile / debug |

### Debugging

| Keys | Action |
|------|--------|
| `<leader>dc` | Continue |
| `<leader>dbt` / `<leader>dbc` / `<leader>dbl` | Toggle / conditional / log-point breakpoint |
| `<leader>dso` / `<leader>dsO` / `<leader>dsi` | Step over / into / out |
| `<leader>dsb` / `<leader>dsc` | Step back / run to cursor |
| `<leader>dl` | Run the last configuration |
| `<leader>dd` | Open the debug console |
| `<leader>du` | Toggle the DAP UI |
| `<leader>dt` | Terminate |

## Zen and zoom

[snacks.nvim](https://github.com/folke/snacks.nvim) zen (replaces true-zen.nvim). Both maps toggle: press them again to leave the mode.

| Keys | Action |
|------|--------|
| `<leader>bm` | Maximize / zoom the current buffer (`Snacks.zen.zoom()`) |
| `<leader>bz` | Zen mode: centered, distraction-free editing (`Snacks.zen()`) |

`:TZFocus` still zooms, and `:TZAtaraxis`, `:TZNarrow` and `:TZMinimalist` still enter zen mode, but they are deprecated and show a one-time notice. Set `disable_plugins.snacks = true` to turn this off. `disable_plugins.truezen` is read as `disable_plugins.snacks`.

## Comments

Line comments use Neovim's built-in commenting. [ts-comments.nvim](https://github.com/folke/ts-comments.nvim) picks the right comment style from treesitter, so embedded languages (JS in `<script>`, JSX in TSX, and so on) get their own syntax.

| Keys | Mode | Action |
|------|------|--------|
| `gcc` | Normal | Toggle line comment (built-in) |
| `gc{motion}` / `gc` | Normal / Visual | Toggle line comments over a motion or selection (built-in) |
| `gco` / `gcO` | Normal | Add a comment on a new line below / above |
| `gcA` | Normal | Add a comment at the end of the line |
| `<leader>/` | Normal / Visual | Same as `gcc` / `gc` |
| `gbc` | Normal | Toggle a block comment around the current line |
| `gb{motion}` / `gb` | Normal / Visual | Toggle a block comment around a motion or selection (e.g. `gbiw`, `gbj`); `.` repeats it |

Block comments use the language's markers, such as `/* */` (C, JS, CSS, ...), `{/* */}` (JSX), `<!-- -->` (HTML, Vue, Markdown), `--[[ ]]` (Lua), `{- -}` (Haskell), `(* *)` (OCaml, F#), `#= =#` (Julia), `#[ ]#` (Nim), `<# #>` (PowerShell), `#| |#` (Racket, Common Lisp, Scheme) and `{ }` (Pascal). Running `gb`/`gbc` again on a wrapped range removes the markers. Languages without block comments (Python, shell, ...) get line comments instead.

Ruby (`=begin`/`=end`) and MATLAB/Octave (`%{`/`%}`) markers must be on their own lines, so `gb` always works on whole lines there: it adds a marker line above and below the range (Ruby's at column 0, MATLAB's at the range's indent). Running it again inside the block, over the marker lines, or `gbc` on either marker line removes them.

Set `disable_plugins.comment = true` to turn off the extra maps above (`gco`, `gcO`, `gcA`, `gb`, `gbc`, `<leader>/`); built-in `gc`/`gcc` stay. `disable_plugins.ts_comments = true` turns off ts-comments.nvim.

Dashboard shortcuts match these maps (e.g. New File → `SPC b n`).

Exact maps depend on which plugins you disable in `codeart_settings.lua`. Explore with which-key or read `lua/plugins/which-key.lua`.

Add your own maps with `extra_which_keys` — see [Configuration](configuration.md).
