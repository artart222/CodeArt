---@meta
---CodeArt v3 schema type definitions for LuaLS / emmylua_ls autocomplete.
---Place `---@type codeart.Settings` above `return { ... }` in user/settings.lua.

---@alias codeart.PluginBackend "lazy"|"vim_pack"
---@alias codeart.Picker "telescope"|"snacks"
---@alias codeart.ResizeKeys "ctrl_arrows"|"shift_hjkl"
---@alias codeart.DebugUi "dap-ui"|"dap-view"
---@alias codeart.NotebookFormat "percent"|"markdown"
---@alias codeart.LuaLsp "lua_ls"|"emmylua_ls"
---@alias codeart.DotnetDebugger "netcoredbg"|"sharpdbg"
---@alias codeart.JavaLsp "jdtls"|"intellij_lsp"
---@alias codeart.KotlinLsp "kotlin_lsp"|"intellij_lsp"
---@alias codeart.ErlangServer "elp"|"erlangls"

---@class codeart.PluginsEnabled
---@field autopairs? boolean
---@field blink_cmp? boolean
---@field catppuccin? boolean
---@field conform? boolean
---@field dashboard? boolean
---@field friendly_snippets? boolean
---@field fugitive? boolean
---@field gitsigns? boolean
---@field indent_blankline? boolean
---@field lint? boolean
---@field lualine? boolean
---@field luasnip? boolean
---@field mason? boolean
---@field mason_lspconfig? boolean
---@field mason_nvim_dap? boolean
---@field moonfly? boolean
---@field neo_tree? boolean
---@field neotest? boolean
---@field nightfly? boolean
---@field nordic? boolean
---@field nvim_bufferline? boolean
---@field nvim_colorizer? boolean
---@field nvim_dap? boolean
---@field nvim_dap_ui? boolean
---@field nvim_enfocado? boolean
---@field nvim_lspconfig? boolean
---@field nvim_ts_autotag? boolean
---@field nvim_web_devicons? boolean
---@field onedark? boolean
---@field outline? boolean
---@field overseer? boolean
---@field plenary? boolean
---@field schemastore? boolean
---@field scrollview? boolean
---@field snacks? boolean
---@field surround? boolean
---@field telescope? boolean
---@field telescope_find_directories? boolean
---@field telescope_fzf_native? boolean
---@field todo_comments? boolean
---@field toggleterm? boolean
---@field tokyonight? boolean
---@field treesitter? boolean
---@field trouble? boolean
---@field ts_comments? boolean
---@field vim_matchup? boolean
---@field which_key? boolean

---@class codeart.PluginsConfig
---@field backend? codeart.PluginBackend Plugin manager backend ("lazy" default; "vim_pack" experimental)
---@field enabled? codeart.PluginsEnabled Positive booleans for core, theme, and tool plugins
---@field opts? table<string, table> Free-form setup() tables merged into each plugin (e.g. conform, blink, snacks)
---@field extra? table[] Inline plugin specs (prefer user/plugins/*.lua for larger setups)

---@class codeart.UiConfig
---@field colorscheme? string Active colorscheme (e.g. "enfocado", "tokyonight", "catppuccin")
---@field picker? codeart.Picker Fuzzy picker backend
---@field smooth_scroll? boolean Enable snacks.nvim smooth scrolling
---@field lualine_style? integer|table Preset index or custom lualine config
---@field indent_style? integer|string|table Preset index, char, or custom indent-blankline config
---@field statusline_hide? string[] Filetypes that hide the global statusline (replaces default list)
---@field cursorline_hide? string[] Filetypes that hide the cursorline (replaces default list)

---@class codeart.BigfileConfig
---@field enabled? boolean Disable heavy features on very large or minified files
---@field notify? boolean Notify when bigfile mode activates
---@field size? number File size threshold in bytes (default 1.5 MiB)
---@field line_length? integer Average line length threshold

---@class codeart.MulticursorKeys
---@field next? string Add cursor at next match
---@field all? string Add cursors at all matches

---@class codeart.MulticursorConfig
---@field enabled? boolean Enable native multicursor (Neovim 0.13+ only)
---@field keys? codeart.MulticursorKeys
---@field statusline? boolean Show active cursor count in lualine
---@field statusline_icon? string Icon shown next to active cursor count

---@class codeart.SessionsConfig
---@field enabled? boolean Automatically manage per-project sessions

---@class codeart.ResizeConfig
---@field enabled? boolean Enable edge-aware split resize mappings
---@field keys? codeart.ResizeKeys Keymap preset ("ctrl_arrows" or "shift_hjkl")
---@field step_h? integer Horizontal resize step
---@field step_v? integer Vertical resize step

---@class codeart.RemoteTuningConfig
---@field enabled? boolean Apply the low-latency defaults in remote sessions
---@field ttimeoutlen? integer|false 'ttimeoutlen' in remote sessions (false leaves it alone)
---@field smooth_scroll? boolean Keep smooth scrolling in remote sessions when true
---@field better_escape? boolean Keep better-escape.nvim in remote sessions when true

---@class codeart.EditorConfig
---@field autoread? boolean Auto-reload buffers changed on disk (native fs-watcher on 0.13+)
---@field better_escape? boolean Enable better-escape.nvim
---@field remote_tuning? boolean|codeart.RemoteTuningConfig Low-latency defaults in SSH / remote sessions (false turns them off)
---@field mkdir_on_save? boolean Create missing parent directories when saving
---@field comment_keymaps? boolean Enable CodeArt comment keymaps
---@field bigfile? codeart.BigfileConfig
---@field multicursor? codeart.MulticursorConfig
---@field sessions? codeart.SessionsConfig
---@field resize? codeart.ResizeConfig

---@class codeart.ToggleConfig
---@field enabled? boolean

---@class codeart.SignatureHintConfig
---@field enabled? boolean Show end-of-line parameter hint while typing
---@field prefix? string Prefix before the virtual text hint
---@field inline? boolean Render hint inline instead of at end of line
---@field hl? string Highlight group for the hint

---@class codeart.LspConfig
---@field inlay_hints? codeart.ToggleConfig
---@field code_lens? codeart.ToggleConfig
---@field signature_hint? codeart.SignatureHintConfig
---@field file_operations? boolean Update imports via LSP when renaming files in neo-tree
---@field lspsaga? boolean Enable lspsaga.nvim UI (off by default)
---@field setup? fun() Extra vim.lsp.config / vim.lsp.enable calls

---@class codeart.DebugConfig
---@field launch_json? boolean Read .vscode/launch.json configurations
---@field filter_launch_json? boolean Filter launch.json configs by current filetype
---@field persistent_breakpoints? boolean Persist breakpoints across sessions
---@field auto_open_ui? boolean Open debug UI automatically when a session starts
---@field ui? codeart.DebugUi Debug UI frontend

---@class codeart.LuaPackOptions
---@field lsp? codeart.LuaLsp

---@class codeart.WebPackOptions
---@field chrome_url? string

---@class codeart.CSharpPackOptions
---@field razor? boolean
---@field easy_dotnet? boolean
---@field netcoredbg_arm64? boolean
---@field debugger? codeart.DotnetDebugger
---@field xaml? boolean

---@class codeart.PythonPackOptions
---@field extra_roots? string[]

---@class codeart.JavaPackOptions
---@field spring? boolean
---@field lsp? codeart.JavaLsp
---@field intellij_accept_eula? boolean

---@class codeart.KotlinPackOptions
---@field lsp? codeart.KotlinLsp
---@field intellij_accept_eula? boolean

---@class codeart.ErlangPackOptions
---@field server? codeart.ErlangServer

---@class codeart.ClojurePackOptions
---@field conjure? boolean
---@field paredit? boolean

---@class codeart.CppPackOptions
---@field cmake? boolean

---@class codeart.RPackOptions
---@field r_nvim? boolean

---@class codeart.PackOptions
---@field lua? codeart.LuaPackOptions
---@field web? codeart.WebPackOptions
---@field csharp? codeart.CSharpPackOptions
---@field python? codeart.PythonPackOptions
---@field java? codeart.JavaPackOptions
---@field kotlin? codeart.KotlinPackOptions
---@field erlang? codeart.ErlangPackOptions
---@field clojure? codeart.ClojurePackOptions
---@field cpp? codeart.CppPackOptions
---@field r? codeart.RPackOptions

---@class codeart.LanguagesConfig
---@field enabled? string[] Enabled language pack names (default { "lua" })
---@field auto_install? boolean Auto-install missing pack tools in background
---@field packs? codeart.PackOptions Per-pack options

---@class codeart.EditingExtra
---@field enabled? boolean
---@field flash? boolean
---@field treesitter_textobjects? boolean
---@field grug_far? boolean

---@class codeart.GitExtra
---@field enabled? boolean
---@field diffview? boolean

---@class codeart.AiExtra
---@field enabled? boolean
---@field codecompanion? boolean

---@class codeart.SidekickExtra
---@field enabled? boolean
---@field sidekick? boolean

---@class codeart.MinimapExtra
---@field enabled? boolean
---@field xmap? boolean

---@class codeart.NotebooksExtra
---@field enabled? boolean
---@field format? codeart.NotebookFormat
---@field markdown? boolean
---@field python? string
---@field jupytext? boolean
---@field molten? boolean
---@field quarto? boolean

---@class codeart.AndroidExtra
---@field enabled? boolean
---@field sdk? string
---@field variant? string
---@field module? string
---@field package? string
---@field logcat_level? string
---@field logcat_max_lines? integer
---@field gradle_tasks? string[]
---@field emulator_args? string[]

---@class codeart.VimtexExtra
---@field enabled? boolean
---@field vimtex? boolean
---@field view_method? string VimTeX viewer method (g:vimtex_view_method); "" picks one per OS

---@class codeart.HeraldExtra
---@field enabled? boolean
---@field herald? boolean
---@field position? "top_left"|"top_center"|"top_right"|"bottom_left"|"bottom_center"|"bottom_right"
---@field filename_mode? "name"|"relative"|"absolute"|"short_path"
---@field show_icons? boolean
---@field show_git_branch? boolean
---@field show_diagnostics? boolean
---@field skip_winbar? boolean Hide labels for buffers displayed only in windows with a winbar

---@class codeart.ExtrasConfig
---@field editing? boolean|codeart.EditingExtra
---@field git? boolean|codeart.GitExtra
---@field ai? boolean|codeart.AiExtra
---@field sidekick? boolean|codeart.SidekickExtra
---@field minimap? boolean|codeart.MinimapExtra
---@field notebooks? boolean|codeart.NotebooksExtra
---@field android? boolean|codeart.AndroidExtra
---@field vimtex? boolean|codeart.VimtexExtra
---@field herald? boolean|codeart.HeraldExtra

---@class codeart.KeymapsConfig
---@field extra? table[] Additional which-key v3 specs

---@class codeart.HooksConfig
---@field after? fun() Hook run after CodeArt finishes setup

---@class codeart.Settings
---@field schema_version? 3 Schema version marker (3 in CodeArt v3.0+)
---@field plugins? codeart.PluginsConfig
---@field ui? codeart.UiConfig
---@field editor? codeart.EditorConfig
---@field lsp? codeart.LspConfig
---@field debug? codeart.DebugConfig
---@field languages? codeart.LanguagesConfig
---@field extras? codeart.ExtrasConfig
---@field keymaps? codeart.KeymapsConfig
---@field hooks? codeart.HooksConfig
