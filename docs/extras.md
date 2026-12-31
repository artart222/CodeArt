# Extras

Extras are small groups of plugins that are **off by default**. A default CodeArt install looks and behaves the same whether you have read this page or not. Turn a group on and you get its plugins and keys; every plugin in it is lazy-loaded on its keys or commands (herald.nvim after startup, on `VeryLazy`), so an extra adds nothing to startup until you use it. The VimTeX extra is the one exception: VimTeX loads at startup when it is on (see below).

```lua
M.config = {
  extras = {
    editing = true, -- flash, treesitter text objects, grug-far
    git = true,     -- diffview-plus
    ai = true,      -- codecompanion (see AI)
    notebooks = true, -- jupytext, molten, quarto (see Notebooks)
    minimap = true, -- xmap.nvim
    android = true, -- Gradle tasks, devices, logcat, emulator (no plugin)
    vimtex = true,  -- VimTeX for LaTeX (SyncTeX, conceal, text objects, compile)
    herald = true,  -- herald.nvim: file name label in each window
  },
}
```

`:CodeArtSetup` offers all seven in the optional plugins question. `:checkhealth codeart` shows which extras are on and which of their plugins are installed.

## Editing extra

`config.extras.editing = true`

| Plugin | What you get |
|--------|--------------|
| [flash.nvim](https://github.com/folke/flash.nvim) | `s` jumps anywhere on screen: type one or two characters, then the label. `S` selects a Treesitter node (a function, a block, an argument). Both work in normal, visual and operator-pending mode: in visual mode `s` extends the selection to the label, and `gUs` + label uppercases up to it. (`ds`, `cs` and `ys` stay nvim-surround's.) |
| [nvim-treesitter-textobjects](https://github.com/nvim-treesitter/nvim-treesitter-textobjects) | Text objects: `af` / `if` (function), `ac` / `ic` (class), `aa` / `ia` (parameter), for example `dif`, `vac`, `cia`. Moves: `]f` / `[f` (next / previous function), `]c` / `[c` (next / previous class). |
| [grug-far.nvim](https://github.com/MagicDuck/grug-far.nvim) | `<leader>fr` opens search and replace for the whole project in a buffer, with ripgrep. `:GrugFar` does the same. |

!!! warning "`s` and `S`"
    With the editing extra on, `s` and `S` are flash. Vim's own `s` (delete a character and insert) is still `cl`, and `S` is still `cc`. **`f`, `t`, `F`, `T` and `/` are not changed**: flash's modes for them are off. Turn them on in `config.flash` if you want them (`modes = { char = { enabled = true } }`).

In diff mode (`:Gvdiffsplit`, Diffview), `]c` and `[c` keep moving between changes, as Vim does.

## Git extra

`config.extras.git = true`

[diffview-plus.nvim](https://github.com/dlyongemallo/diffview-plus.nvim) is the maintained fork of diffview.nvim (the original has not had a commit since June 2024). It has the same commands (`:DiffviewOpen`, `:DiffviewFileHistory`, ...) and the same `diffview` Lua module.

| Keys | What it does |
|------|--------------|
| `<leader>gD` | Open a tab with every change in the repository, side by side, with a file panel |
| `<leader>gH` | History of the current file, one commit at a time |
| `<leader>gX` | Close Diffview |

During a merge or rebase with conflicts, `:DiffviewOpen` shows a 3-way merge view (yours, the result, theirs). The other git tools stay as they are: gitsigns (`<leader>gd` diffs this file, hunks on `<leader>g`), vim-fugitive (`:Git`) and lazygit (`<leader>tl`).

## AI extra

`config.extras.ai = true`

[CodeCompanion](https://github.com/olimorris/codecompanion.nvim): a chat buffer on `<leader>aa` (in visual mode it adds the selection) and inline edits on `<leader>ai`, with the LLM you set in `config.codecompanion`, including a local model through Ollama. See [AI](ai.md) for choosing the LLM.

## sidekick extra

`config.extras.sidekick = true`

[sidekick.nvim](https://github.com/folke/sidekick.nvim): GitHub Copilot next edit suggestions and a terminal for AI command-line tools, next to CodeCompanion. Off by default and separate from the AI extra. Keys and setup: [AI](ai.md#sidekick).

## Notebooks extra

`config.extras.notebooks = true`

Jupyter notebooks in Neovim: [jupytext.nvim](https://github.com/GCBallesteros/jupytext.nvim) opens `.ipynb` files as text, [molten-nvim](https://github.com/benlubas/molten-nvim) runs cells in a Jupyter kernel with the output under the cell (`<leader>jr` runs the cell), and [quarto-nvim](https://github.com/quarto-dev/quarto-nvim) with [otter.nvim](https://github.com/jmbuhr/otter.nvim) gives code cells in Markdown and Quarto files their language servers. It needs Python tools that CodeArt cannot install for you; `:checkhealth codeart` tells you what is missing. See [Notebooks](notebooks.md).

## Minimap extra

`config.extras.minimap = true`

[xmap.nvim](https://github.com/ivantokar/xmap.nvim) is an Xcode-style minimap: a narrow window beside the current split with a compact copy of the buffer, Tree-sitter symbols with icons (functions, classes, headings, `TODO` markers) and, on each line, how far up or down it is from the cursor. It follows you between splits and uses your colorscheme's highlight groups.

| Keys | What it does |
|------|--------------|
| `<leader>Mm` | Toggle the minimap (`:XmapToggle`) |
| `<leader>Mf` | Move into the minimap: move with the usual motions, `<CR>` jumps to the line, `q` closes it |
| `<leader>Ms` | Choose which kinds of symbols it shows, for this session (`:XmapSymbols`) |
| `<leader>Mr` | Redraw it (`:XmapRefresh`) |

xmap's own `<leader>mm` / `<leader>mf` / `<leader>ms` are turned off because `<leader>m` is the `cpp` pack's CMake group. It covers the filetypes it has symbol rules for: Lua, Markdown, C, C++, Rust, Swift, TypeScript and TSX. In other buffers the toggle does nothing; add a filetype to `config.xmap.filetypes` to get a plain-text minimap there. Options go in `config.xmap` (for example `width`, `side = "left"`, `auto_open = true`), see its README.

## Android extra

`config.extras.android = true`

Build, install, run and debug-print Android apps without leaving Neovim. There is no plugin behind it: Gradle tasks run through [overseer.nvim](https://github.com/stevearc/overseer.nvim) (in a terminal split when overseer is off), and `adb` and the emulator are run directly. Nothing loads until you press a key.

| Keys | What it does |
|------|--------------|
| `<leader>Ag` | Pick a Gradle task: `assembleDebug`, `installDebug`, `test`, `connectedAndroidTest`, `lint`, `clean`, `bundleRelease`, your `config.android.gradle_tasks`, or type any other |
| `<leader>Ab` | Build the variant (`assembleDebug`) |
| `<leader>Ai` | Install the variant on the device (`installDebug`) |
| `<leader>Ar` | Install, then start the app's launcher activity |
| `<leader>At` | Unit tests (`gradle test`) |
| `<leader>Ad` | Pick the device from `adb devices` (or start an emulator from there) |
| `<leader>Ae` | Start an emulator: lists the AVDs from `emulator -list-avds` |
| `<leader>Al` | Logcat for the app: start it, or stop it when it runs |
| `<leader>Ac` | Clear the logcat buffer |
| `<leader>AI` | What CodeArt found: SDK, `adb`, `emulator`, project, app module, application id, device |

`:CodeArtAndroid` does the same from the command line: `gradle [task ...]`, `build`, `install`, `run`, `test`, `devices`, `emulator [avd]`, `logcat [level]`, `stop`, `clear` and `info`, with completion for the actions, tasks, levels and AVD names. The Gradle tasks are also in `<leader>Rp` as `android: <task>`, next to the `java` pack's Gradle tasks, so `<leader>Rr` reruns them. In Android projects the `java` pack leaves out `gradle run`, which has no meaning there.

**The SDK.** CodeArt looks for it in `config.android.sdk`, then `ANDROID_HOME`, `ANDROID_SDK_ROOT`, `sdk.dir` in the project's `local.properties` (Android Studio writes it), then where Android Studio installs it (`~/Library/Android/sdk` on macOS, `~/Android/Sdk` on Linux, `%LOCALAPPDATA%\Android\Sdk` on Windows). `adb` comes from `platform-tools/` and the emulator from `emulator/` in it, else from your `PATH`. When one is missing, the key tells you which variable to set or which SDK package to install, and `:checkhealth codeart` has an "Android extra" section with the SDK, `adb`, the emulator and its AVDs, the JDK Gradle will use (it suggests Android Studio's own when there is none) and the project in the working directory.

**The project** is the folder with `settings.gradle(.kts)` (or `gradlew`) above the current file, when a build file there or in a folder right under it applies an Android plugin (`com.android.application`, `com.android.library`, ..., version catalog aliases such as `alias(libs.plugins.android.application)` too). The project's `./gradlew` is used, else `gradle` on your `PATH`.

**The device.** The device you pick with `<leader>Ad` is used until it disconnects; when only one device is connected it is used without asking. Gradle gets it as `ANDROID_SERIAL`, so `installDebug` and `connectedAndroidTest` go to that device, and `adb` gets it as `-s <serial>`. An emulator you start with `<leader>Ae` becomes the device once it has booted.
The `android: <task>` templates in `<leader>Rp` (and `<leader>Rr`) check the device the same way before a task that needs one (`install...`, `uninstall...`, `connected...`) starts: the picked device while it is connected, else the only connected one, else the picker. If you cancel the picker, the task does not start.

**Logcat** opens in a split at the bottom and shows only your app's lines: the process ids of the application id (read from `applicationId`, else `namespace`, in the app module's build file, else the manifest's `package`), followed across restarts through ActivityManager's "Start proc" lines. It starts with the last 1000 lines, so a crash from just before is there. Errors and warnings are colored; `q` closes the window, `<C-c>` or `<leader>Al` stops it. `:CodeArtAndroid logcat W` starts it from warnings up for one time.

```lua
M.config = {
  extras = { android = true },
  android = {
    sdk = "",              -- "" = ANDROID_HOME, ANDROID_SDK_ROOT, local.properties, the usual folder
    variant = "debug",     -- for <leader>Ab / Ai / Ar: "release", "freeDebug", ...
    module = "",           -- the app module; "" = "app" or the first application module
    package = "",          -- application id for run and logcat; "" = read from the build file
    logcat_level = "I",    -- lowest priority logcat shows: V, D, I, W, E or F
    logcat_max_lines = 10000,
    gradle_tasks = { "dependencies" }, -- more tasks for the <leader>Ag picker
    emulator_args = { "-no-snapshot-load" }, -- added to `emulator -avd <name>`
  },
}
```

With `module` set, the variant's tasks run as `:<module>:assembleDebug` and so on. Set `package` when the debug build has an `applicationIdSuffix` (for example `"com.example.app.debug"`): CodeArt reads `applicationId` but not the suffix.

For code intelligence in Android sources add the `kotlin` and `java` packs to `languages` (`:checkhealth codeart` reminds you). Their language servers work on the Kotlin and Java code, but they do not know the Android SDK's classes the way Android Studio does, and there are no layout or resource previews.

## VimTeX extra {#vimtex-extra}

```lua
return {
  schema_version = 3,
  extras = { vimtex = true },
}
```

[VimTeX](https://github.com/NvimTeX/vimtex) (v3, now in the NvimTeX GitHub org) adds LaTeX editing tools to the `tex` pack: SyncTeX forward and inverse search with a PDF viewer, concealing of math and commands, text objects and commands for environments, commands and delimiters (`die`, `cse`, ...), a table of contents, and compiling and viewing from Neovim. It works in `tex`, `plaintex` and `bib` buffers.

texlab stays the language server, and completion stays texlab's through blink.cmp: CodeArt turns VimTeX's own completion off (`g:vimtex_complete_enabled = 0`), so VimTeX does not replace `omnifunc` in tex buffers. VimTeX's docs say there is no known conflict between texlab and VimTeX.

Unlike the other extras, VimTeX is loaded at startup when the extra is on, not on a key or command. VimTeX asks for this: it is a filetype plugin that already loads only for tex files, and inverse search from the PDF viewer runs the global `:VimtexInverseSearch` command, which lazy-loading would break. With the extra off, VimTeX is not on the plugin list and nothing changes.

VimTeX's keys use its own prefix, `<localleader>l` (`<localleader>` is `\` by default), so they do not clash with CodeArt's `<leader>` keys:

| Keys | What it does |
|------|--------------|
| `<localleader>ll` | Compile (latexmk, continuous) |
| `<localleader>lv` | View the PDF (forward search) |
| `<localleader>lr` | Reverse search: show the cursor position in the PDF |
| `<localleader>le` | Show the errors (quickfix) |
| `<localleader>lt` | Table of contents |
| `<localleader>lk` / `<localleader>lc` | Stop compiling / clean auxiliary files |
| `die`, `cse`, `dsc`, ... | Text objects and changes for environments, commands and delimiters |

The PDF viewer is picked per system, only when it is installed: Skim on macOS, zathura on Linux, and on Windows SumatraPDF, which VimTeX already uses by default when it is on `PATH`. Without one, VimTeX's default viewer is kept (`open` on macOS, `xdg-open` on Linux). Choose another viewer with `extras.vimtex.view_method` (a value of `g:vimtex_view_method`, for example `"sioyek"` or `"general"`):

```lua
return {
  schema_version = 3,
  extras = { vimtex = { enabled = true, view_method = "sioyek" } },
}
```

Other VimTeX options are `vim.g.vimtex_*` variables; set them in `hooks.after`, which runs after the plugins are set up and before a tex file is read. Setting `vim.g.vimtex_view_method` or `vim.g.vimtex_complete_enabled` there replaces CodeArt's choice. Inverse search needs a one-time setting in the PDF viewer; see `:h vimtex-synctex-inverse-search`.

VimTeX needs Neovim 0.12.4 or newer, and compiling needs a TeX distribution with latexmk.

## herald extra {#herald-extra}

```lua
return {
  schema_version = 3,
  extras = { herald = true },
}
```

[herald.nvim](https://github.com/lesnik2u/herald.nvim) (MIT) puts a small floating label with the file's icon and name in the top-right corner of each window. This helps tell splits apart. It loads after startup, on `VeryLazy`, and adds no keys. Restart Neovim after changing the setting; run `:Lazy install` the first time to install the plugin.

CodeArt's global status line (lualine) shows the active window's file name, Git branch and diagnostics, and bufferline lists all open buffers at the top. By default, herald labels show only the file icon and name, without repeating the branch, diagnostics, modified state or read-only state. The file name identifies the file in each individual split, including inactive ones. You can add the branch or diagnostics with the options below. herald does not change the status line or bufferline.

CodeArt has no winbar by default (lspsaga's `symbol_in_winbar` is off). If a window has a winbar, for example because you enabled lspsaga's winbar, herald hides the label for a buffer when every window showing that buffer has a winbar. Set `skip_winbar = false` to show labels there too. Labels are also hidden on the dashboard, in unnamed buffers, in plugin sidebars such as neo-tree, and in windows narrower than 15 columns. The label leaves two columns on the right for the scrollbar.

`:Herald toggle` hides or shows the labels; `:Herald hide`, `:Herald show` and `:Herald refresh` are also available.

| Option | Default | Values |
|--------|---------|--------|
| `position` | `"top_right"` | `top_left`, `top_center`, `top_right`, `bottom_left`, `bottom_center`, `bottom_right` |
| `filename_mode` | `"name"` | `name`, `relative`, `absolute`, `short_path` |
| `show_icons` | `true` | Uses nvim-web-devicons; no icons when that plugin is disabled |
| `show_git_branch` | `false` | Adds the Git branch from gitsigns.nvim |
| `show_diagnostics` | `false` | Adds diagnostic counts |
| `skip_winbar` | `true` | Hides labels as described above when the buffer's windows have a winbar |

```lua
return {
  schema_version = 3,
  extras = {
    herald = {
      enabled = true,
      position = "bottom_right",
      filename_mode = "short_path",
      show_git_branch = true,
      show_diagnostics = false,
    },
  },
}
```

With v2 settings, turn it on with `config.extras.herald = true` and put the same options in `config.herald`. Migration to v3 keeps these settings.

herald.nvim needs Neovim 0.9 or newer; CodeArt itself needs Neovim 0.12 or newer.

## Turning one plugin off

Each plugin in an extra also has a `disable_plugins` flag. `true` drops that plugin while the rest of the extra stays on:

```lua
M.config = { extras = { editing = true } }
M.disable_plugins = {
  flash = true, -- keep text objects and grug-far, leave s / S alone
}
```

| Extra | Flags |
|-------|-------|
| editing | `flash`, `treesitter_textobjects`, `grug_far` |
| git | `diffview` |
| ai | `codecompanion` |
| sidekick | `sidekick` |
| notebooks | `jupytext`, `molten`, `quarto` |
| minimap | `xmap` |
| android | none (no plugins) |
| vimtex | `vimtex` |
| herald | `herald` |

## Plugin options

Options are merged into each plugin's setup: `config.flash`, `config.treesitter_textobjects`, `config.grug_far`, `config.diffview`, `config.codecompanion`, `config.jupytext`, `config.molten`, `config.quarto`, `config.otter` and `config.xmap`. The notebooks extra also has its own `config.notebooks` table (see [Notebooks](notebooks.md#options)).

```lua
M.config = {
  extras = { git = true },
  diffview = {
    view = { merge_tool = { layout = "diff3_mixed" } },
  },
}
```

## Not in the extras

People asked about these. They work fine as your own plugins (see [Extra plugins](configuration.md#extra-plugins)):

- **neogit**: a Magit-style git interface. CodeArt already has lazygit and fugitive for that; neogit can use diffview-plus for its diffs.
- **codediff.nvim**: a VS Code-style diff viewer. Young and downloads a compiled binary.
- **Other AI plugins** (copilot.lua, claudecode.nvim): recipes in [AI](ai.md#other-ai-plugins).
