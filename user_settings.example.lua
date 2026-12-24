-- CodeArt user settings (example / template).
--
-- On first start CodeArt copies this file to `user/settings.lua` in the
-- config folder (:CodeArtConfig opens it). Edit THAT file, not this one:
-- the user/ folder is ignored by git, so :CodeArtUpdate never touches or
-- conflicts with it. Next to it you can add:
--   user/plugins/*.lua   lazy.nvim specs: new plugins, or changes to built-in ones
--   user/languages/*.lua your own language packs (or a replacement for a built-in one)
--   user/keymaps.lua     key maps, run after CodeArt's
--   user/autocmds.lua    autocommands, run after user/keymaps.lua
--
-- Your file is deep-merged over the built-in defaults in
-- lua/codeart/defaults.lua with vim.tbl_deep_extend("force", ...):
--   * Only set what you want to change; everything else keeps its default.
--   * Nested tables (disable_plugins, config.*) merge key by key.
--   * Lists (additional_plugins, extra_which_keys) REPLACE the default list.
--   * Functions (config.lsp, config.other_configs) replace the default function.
--   * Unknown keys (typos, names renamed in 2.0) are ignored and listed in a
--     warning after startup. Plugin option tables under config.* are passed
--     to the plugin as-is and not checked.
--
-- Everything below is commented out, so an unedited copy behaves exactly like
-- the defaults. Uncomment and change what you need, or run :CodeArtSetup to
-- set the languages, theme, picker and plugins with a few questions.

local M = {}

-- local map = require("codeart.utils").map
-- local wk_add = require("codeart.utils").wk_add

-- Extra which-key mappings (which-key v3 specs via wk_add):
-- M.extra_which_keys = {}
-- wk_add({
--   { "<leader>ff", ":Telescope find_files<CR>", desc = "Find File" },
-- }, { mode = "n" }, M.extra_which_keys)

-- Language packs: everything a language needs (language servers, formatter,
-- linter, treesitter parsers and debugger), installed with Mason after
-- startup. Built-in packs: bash, cpp (C/C++), csharp, dart, docker, elixir,
-- go, java, kotlin, lua, markdown, nix, php, powershell, python, r, ruby,
-- rust, sql, swift, terraform, tex (LaTeX, Typst), toml, vue, web
-- (JavaScript, TypeScript, HTML, CSS, JSON), yaml, zig. Your own packs go in
-- user/languages/<name>.lua.
-- The default is { "lua" }; setting this replaces the list and {} turns
-- every pack off. :CodeArtLanguages shows what is installed.
-- M.languages = { "python", "web", "lua" }

-- Disable plugins with `true`. Shown values are the defaults.
M.disable_plugins = {
  -- plenary = false,

  -- tokyonight = false,
  -- nightfly = false,
  -- moonfly = false,
  -- nordic = false,
  -- onedark = false,
  -- catppuccin = true,
  -- nvim_enfocado = false,

  -- nvim_dap = false,
  -- nvim_dap_ui = false,
  -- mason_nvim_dap = false,

  -- telescope_fzf_native = false,
  -- telescope_find_directories = false,
  -- telescope = false,

  -- scrollview = false,
  -- smooth_scroll = true, -- snacks.nvim smooth scrolling (off by default)

  -- blink_cmp = false,
  -- luasnip = false,
  -- friendly_snippets = false,

  -- nvim_web_devicons = false,
  -- lualine = false,
  -- nvim_bufferline = false,
  -- indent_blankline = false,

  -- better_escape = true,

  -- snacks = false, -- zen mode, buffer zoom, and optional smooth scrolling (snacks.nvim)
  -- neo_tree = false,
  -- treesitter = false,
  -- nvim_colorizer = false,
  -- dashboard = false,
  -- nvim_lspconfig = false,
  -- mason = false,
  -- mason_lspconfig = false,
  -- conform = false,
  -- lint = false,
  -- lspsaga = true, -- off by default since 2.3; false turns lspsaga.nvim back on
  -- outline = false,
  -- trouble = false,
  -- surround = false,
  -- signature_hint = false, -- eol virtual-text hint for the active LSP parameter
  -- toggleterm = false,
  -- fugitive = false,
  -- gitsigns = false,
  -- autopairs = false,
  -- nvim_ts_autotag = false,
  -- todo_comments = false,
  -- which_key = false,
  -- mkdir = false, -- create missing parent directories on save (built-in autocmd)
  -- comment = false, -- CodeArt comment keymaps: gco, gcO, gcA, gb, gbc, <leader>/
  -- ts_comments = false,
  -- vim_matchup = false,
  -- resize = false, -- edge-aware split resizing
  -- neotest = false, -- run tests from the editor (<leader>T, :CodeArtTest)
  -- lsp_file_operations = false, -- renaming a file in neo-tree updates imports through the LSP
  -- overseer = false, -- run and build project tasks (<leader>R, :CodeArtRun, :CodeArtBuild)
  -- schemastore = false, -- SchemaStore.nvim JSON schemas for jsonls (web pack)
  -- Plugins of the opt-in extras (config.extras below); true drops one:
  -- flash = false, -- editing extra: s / S jumps
  -- treesitter_textobjects = false, -- editing extra: af/if, ac/ic, aa/ia, ]f/[f, ]c/[c
  -- grug_far = false, -- editing extra: <leader>fr search and replace
  -- diffview = false, -- git extra: diffview-plus.nvim
  -- codecompanion = false, -- ai extra: codecompanion.nvim
  -- jupytext = false, -- notebooks extra: jupytext.nvim (.ipynb files as text)
  -- molten = false, -- notebooks extra: molten-nvim (run cells, <leader>j)
  -- quarto = false, -- notebooks extra: quarto-nvim and otter.nvim (LSP in cells)
  -- xmap = false, -- minimap extra: xmap.nvim
}

-- Extra lazy.nvim plugin specs. Setting this replaces the default list
-- (which adds Mofiqul/vscode.nvim). Use {} for no extra plugins. You can
-- also put specs in user/plugins/<name>.lua files (one file per plugin).
-- M.additional_plugins = {
--   {
--     "Mofiqul/vscode.nvim",
--     colorscheme = "vscode",
--   },
-- }

M.config = {
  -- Fuzzy picker for the find (<leader>f), git, colorscheme and diagnostics
  -- maps and the dashboard: "telescope" (default) or "snacks" (the
  -- snacks.nvim picker; Telescope is then not loaded). Picker options go in
  -- config.telescope or config.snacks.picker.
  -- picker = "telescope",

  -- Colorscheme, applied after other_configs (so it wins over a colorscheme
  -- set there). :CodeArtSetup sets this with a live preview.
  -- colorscheme = "tokyonight",

  -- Language packs (see M.languages above). Set auto_install = false to
  -- install pack tools only with :CodeArtLanguages install. Options of
  -- single packs go in a table named after the pack.
  -- language_packs = {
  --   auto_install = true,
  --   lua = { lsp = "lua_ls" }, -- or "emmylua_ls" (EmmyLuaLs)
  --   web = { chrome_url = "http://localhost:5173" }, -- page Chrome debugging opens
  --   csharp = { razor = false, easy_dotnet = false }, -- Razor/Blazor, :Dotnet
  --   -- csharp.netcoredbg_arm64 = true: Samsung's arm64 netcoredbg on Apple silicon
  --   -- csharp.debugger = "netcoredbg" | "sharpdbg": the .NET debugger
  --   -- csharp.xaml = false: .xaml / .axaml files as XML, with lemminx
  --   python = { extra_roots = {} }, -- more folders for basedpyright (multi-root)
  --   java = { spring = false }, -- Spring Boot language server (application.yml, beans)
  --   cpp = { cmake = true }, -- cmake-tools.nvim in CMake projects (<leader>m)
  --   r = { r_nvim = true }, -- R.nvim, the R console
  --   clojure = { conjure = true, paredit = true }, -- Conjure (REPL), nvim-paredit
  --   erlang = { server = "elp" }, -- or "erlangls" (Erlang LS)
  -- },

  -- conform.nvim. Default: format on save with LSP fallback. Formatters are opt-in.
  -- conform = {
  --   format_on_save = {
  --     timeout_ms = 500,
  --     lsp_fallback = true,
  --   },
  --   formatters_by_ft = {
  --     lua = { "stylua" },
  --   },
  -- },

  -- nvim-lint: opt-in only (no defaults). Install linters via Mason, then configure:
  -- lint = {
  --   linters_by_ft = {
  --     python = { "flake8" },
  --     sh = { "shellcheck" },
  --   },
  -- },

  -- nvim-treesitter (main): opt-in parsers only (no defaults).
  -- treesitter = {
  --   ensure_installed = { "lua", "vim", "python" },
  -- },

  -- snacks.nvim. Zen (and zoom) is on by default; smooth scrolling is off
  -- (`disable_plugins.smooth_scroll`). When scrolling is on, the cursor is
  -- hidden during the animation (needs termguicolors).
  -- snacks = {
  --   zen = { enabled = true },
  --   scroll = {
  --     hide_cursor = true,
  --     animate_repeat = {
  --       delay = 300,
  --       duration = { step = 5, total = 15 },
  --     },
  --   },
  -- },

  -- blink.cmp. Signature help is on by default. <C-k> toggles the floating
  -- window in insert mode (this takes over i_CTRL-K digraphs).
  -- blink = {
  --   signature = {
  --     enabled = true,
  --     window = { show_documentation = true, border = "single" },
  --   },
  -- },

  -- End-of-line hint for the active parameter (independent of blink.cmp).
  -- signature_hint = {
  --   enabled = true,
  --   prefix = "",
  --   inline = false,
  --   hl = "LspSignatureActiveParameter",
  -- },

  -- Inlay hints from the language server; <leader>lH toggles them.
  -- inlay_hints = {
  --   enabled = true,
  -- },

  -- Code lens from the language server; <leader>lc runs one, <leader>lC
  -- toggles them.
  -- code_lens = {
  --   enabled = true,
  -- },

  -- Debugging (docs/debugging.md): .vscode/launch.json from the working
  -- directory or above the file, only the file's configurations on <F5>,
  -- breakpoints saved per file, and the debug UI opening with a session.
  -- ui is "dap-ui" (nvim-dap-ui) or "dap-view" (nvim-dap-view, with its
  -- options in config.dapview).
  -- debug = {
  --   launch_json = true,
  --   filter_launch_json = true,
  --   persistent_breakpoints = true,
  --   auto_open_ui = true,
  --   ui = "dap-ui",
  -- },

  -- Sessions (resession.nvim). With enabled = true the open files, windows
  -- and tabs are saved per working directory when you quit; load them with
  -- :CodeArtSession load or <leader>sl (never on their own).
  -- sessions = {
  --   enabled = false,
  -- },

  -- Opt-in extras, all off by default (docs/extras.md):
  --   editing: flash.nvim on s / S (f, t and / are left alone), treesitter
  --            text objects and moves, grug-far search and replace (<leader>fr)
  --   git:     diffview-plus.nvim (<leader>gD diff, <leader>gH file history)
  --   ai:      codecompanion.nvim (<leader>aa chat, <leader>ai inline edit);
  --            pick the LLM in config.codecompanion (docs/ai.md)
  --   notebooks: Jupyter notebooks (docs/notebooks.md): jupytext.nvim opens
  --            .ipynb files as text, molten-nvim runs cells in a kernel
  --            (keys under <leader>j), quarto-nvim + otter.nvim give LSP in
  --            code cells. Needs Python with pynvim and jupyter_client.
  --   minimap: xmap.nvim, a code minimap beside the window (<leader>Mm
  --            toggles, <leader>Mf focuses); options in config.xmap
  --   android: Gradle tasks, the device, logcat and the emulator for
  --            Android apps (<leader>A, :CodeArtAndroid); options in
  --            config.android
  -- extras = {
  --   editing = false,
  --   git = false,
  --   ai = false,
  --   notebooks = false,
  --   minimap = false,
  --   android = false,
  -- },

  -- Android extra (config.extras.android). "" values are found for you.
  -- android = {
  --   sdk = "", -- the SDK folder; "" = ANDROID_HOME / ANDROID_SDK_ROOT
  --   variant = "debug", -- build variant for <leader>Ab / Ai / Ar
  --   module = "", -- the app module; "" = app
  --   package = "", -- application id for run and logcat
  --   logcat_level = "I", -- V, D, I, W, E or F
  --   logcat_max_lines = 10000,
  --   gradle_tasks = {}, -- more tasks for the <leader>Ag picker
  --   emulator_args = {}, -- e.g. { "-no-snapshot-load" }
  -- },

  -- Notebooks extra: how notebooks open and which Python runs molten.
  --   format   "percent" (a script with `# %%` cells), "markdown" (code in
  --            fences) or "quarto" (.qmd, needs the quarto command)
  --   markdown true: LSP in the code cells of Markdown files with python,
  --            r or julia code
  --   python   Python with pynvim and jupyter_client ("" = Neovim's own)
  -- notebooks = {
  --   format = "percent",
  --   markdown = true,
  --   python = "",
  -- },

  -- Run and build tasks (overseer.nvim, <leader>R): options merged into
  -- require("overseer").setup().
  -- overseer = {},

  -- Edge-aware split resize. Default keys are <C-Left/Right/Up/Down>.
  -- On macOS, Ctrl+Left/Right switch Spaces by default; use "shift_hjkl"
  -- to restore the old Shift+h/j/k/l maps (this remaps H/J/K/L).
  -- resize = {
  --   keys = "ctrl_arrows",
  --   step_h = 3,
  --   step_v = 1,
  -- },

  -- Filetypes whose windows hide the global statusline / the cursorline.
  -- Setting a list replaces the default list (see lua/codeart/defaults.lua),
  -- so copy the defaults first if you only want to add one.
  -- statusline_hide = { "dashboard", "alpha", "TelescopePrompt", "TelescopeResults", "lazy", "lspinfo", "mason", "neo-tree", "neo-tree-popup" },
  -- cursorline_hide = { "dashboard", "alpha", "TelescopePrompt", "TelescopeResults", "lazy", "lspinfo", "mason", "neo-tree", "neo-tree-popup", "toggleterm", "dap-repl", "dapui_console" },

  -- lsp = function()
  --   vim.lsp.config("lua_ls", {})
  --   vim.lsp.enable("lua_ls")
  -- end,

  -- Runs after everything else loads. Default sets the enfocado colorscheme.
  -- other_configs = function()
  --   vim.cmd("colorscheme enfocado")
  -- end,
}

return M
