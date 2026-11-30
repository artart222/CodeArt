# Key maps

Leader is **Space** (`<leader>`). Press Space and wait for [which-key](https://github.com/folke/which-key.nvim) to list groups.

Common groups (when the related plugin is enabled):

| Keys | Group |
|------|--------|
| `<leader>b` | Buffer (e.g. `<leader>bn` new buffer, `<leader>bm` maximize / zoom, `<leader>bz` zen mode) |
| `<leader>f` | Find / Telescope (`ff` file, `fd` directory, `fw` word, `fB` bookmarks) |
| `<leader>g` | Git |
| `<leader>l` | LSP |
| `<leader>n` | Neo-tree |
| `<leader>t` | Terminal (ToggleTerm) |
| `<leader>d` | Debugging (DAP) |
| `<leader>c` | Colorscheme |
| `<leader>r` | Format (conform + LSP fallback, or LSP if conform disabled) |
| `<leader>/` | Toggle comment (line, or selection in visual mode) |
| `<leader>?` | which-key buffer maps help |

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
