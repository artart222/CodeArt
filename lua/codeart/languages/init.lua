-- Language packs: one setting turns on everything a language needs.
--
--   languages = { "python", "web", "lua" }   -- in user/settings.lua
--
-- Each pack is a plain table that lists
-- the language servers, formatters, linters, treesitter parsers, debug
-- adapter and Mason packages for that language. Built-in packs live in
-- lua/codeart/languages/<name>.lua; your own go in <config>/user/languages/<name>.lua
-- (next to user/settings.lua, git-ignored) and replace a built-in pack
-- with the same name. This module validates the
-- user's list, merges the active packs, and hands the result to the plugin
-- configs (conform, nvim-lint, nvim-treesitter, mason-lspconfig, nvim-dap)
-- and to the installer (lua/codeart/languages/install.lua).
--
-- Pack fields (all optional except name):
--   name             string, the name used in `languages`
--   description      string, shown by :CodeArtLanguages and :checkhealth
--   filetypes        string[], the filetypes the pack is for
--   filetype         table for vim.filetype.add(), applied while the pack is
--                    active: filetypes Neovim does not detect on its own
--   lsp              string[], server names (nvim-lspconfig / vim.lsp.config)
--   lsp_config       table<string, vim.lsp.Config>, defaults for those servers
--   lsp_exclude      string[], Mason packages mason-lspconfig must not start
--                    as a language server (e.g. stylua, used as a formatter)
--   formatters_by_ft table<string, string[]>, conform.nvim formatters
--   formatters       table<string, table>, conform.nvim formatter overrides
--   linters_by_ft    table<string, string[]>, nvim-lint linters
--   treesitter       string[], nvim-treesitter parsers
--   dap              fun(dap), sets up debug adapters and configurations
--   test             fun(): neotest adapter (or a list of them), called when
--                    neotest loads; see docs/testing.md
--   test_plugins     lazy.nvim specs for the adapter(s) `test` returns; on
--                    only while the pack is active and neotest is not disabled
--   plugins          lazy.nvim specs for other plugins the pack needs; on
--                    only while the pack is active
--   lsp_managed      table<string, string>, servers a plugin starts itself
--                    (server name -> plugin name). CodeArt and mason-lspconfig
--                    leave them alone, e.g. { rust_analyzer = "rustaceanvim" }
--   mason            (string | { [1]: string, needs: string | string[] })[]
--                    Mason packages; `needs` is a program that must be on
--                    PATH to install or run it (any of a list is enough)
--   needs            string | string[], a program the pack's tools need on
--                    PATH to be useful (any of a list is enough) when no
--                    Mason package says so, e.g. "dart" for a server that
--                    comes with its SDK; :checkhealth codeart reports it
--   commands         table<string, { [1]: fun(opts), desc?: string, nargs?:
--                    string|integer, complete?: any }>, user commands
--                    created while the pack is active
--   run              run and build templates for overseer.nvim (<leader>R),
--                    offered whether or not the pack is active; fields in
--                    lua/codeart/run_templates.lua
--
-- User settings always win: config.conform, config.lint,
-- config.treesitter.ensure_installed, config.lsp and dap configurations you
-- define yourself are applied over (or next to) what the packs set.

local M = {}

-- Packs shipped with CodeArt (lua/codeart/languages/<name>.lua).
M.builtin = {
  "bash",
  "clojure",
  "cpp",
  "csharp",
  "dart",
  "docker",
  "elixir",
  "erlang",
  "go",
  "java",
  "kotlin",
  "lua",
  "markdown",
  "nix",
  "php",
  "powershell",
  "python",
  "r",
  "ruby",
  "rust",
  "sql",
  "swift",
  "terraform",
  "tex",
  "toml",
  "vue",
  "web",
  "yaml",
  "zig",
}

-- Every pack that can be used: built-in plus user packs (sorted; filled by
-- scan_user()).
M.available = vim.deepcopy(M.builtin)

-- Used when `languages` is missing from user/settings.lua (see defaults.lua).
M.default = { "lua" }

-- Other names for a pack. `languages = { "c", "typescript" }` works.
M.aliases = {
  c = "cpp",
  ["c++"] = "cpp",
  cxx = "cpp",
  objc = "cpp",
  ["c#"] = "csharp",
  cs = "csharp",
  dotnet = "csharp",
  dockerfile = "docker",
  compose = "docker",
  golang = "go",
  md = "markdown",
  py = "python",
  python3 = "python",
  luajit = "lua",
  rs = "rust",
  sh = "bash",
  shell = "bash",
  zsh = "bash",
  javascript = "web",
  js = "web",
  typescript = "web",
  ts = "web",
  html = "web",
  css = "web",
  json = "web",
  node = "web",
  yml = "yaml",
  postgresql = "sql",
  postgres = "sql",
  mysql = "sql",
  sqlite = "sql",
  rb = "ruby",
  rails = "ruby",
  kt = "kotlin",
  tf = "terraform",
  opentofu = "terraform",
  tofu = "terraform",
  hcl = "terraform",
  pwsh = "powershell",
  ps1 = "powershell",
  vuejs = "vue",
  flutter = "dart",
  latex = "tex",
  typst = "tex",
  bibtex = "tex",
  nixos = "nix",
  ex = "elixir",
  swiftui = "swift",
  exs = "elixir",
  phoenix = "elixir",
  heex = "elixir",
  erl = "erlang",
  otp = "erlang",
  rebar = "erlang",
  rebar3 = "erlang",
  clj = "clojure",
  cljs = "clojure",
  clojurescript = "clojure",
  edn = "clojure",
  bb = "clojure",
  babashka = "clojure",
  lisp = "clojure",
  commonlisp = "clojure",
  fennel = "clojure",
  fnl = "clojure",
  rlang = "r",
  rstats = "r",
  rmd = "r",
  rmarkdown = "r",
}

-- Fields a pack may have and their type (see the top of this file).
M.fields = {
  name = "string",
  description = "string",
  filetypes = "list",
  filetype = "map_of_tables",
  lsp = "list",
  lsp_config = "map_of_tables",
  lsp_exclude = "list",
  formatters_by_ft = "map_of_lists",
  formatters = "map_of_tables",
  linters_by_ft = "map_of_lists",
  treesitter = "list",
  dap = "function",
  test = "function",
  test_plugins = "specs",
  plugins = "specs",
  lsp_managed = "map_of_strings",
  mason = "mason",
  needs = "needs",
  run = "run",
  commands = "commands",
}

-- Filled by setup().
M.names = {} -- active pack names, in the user's order, without duplicates
M.packs = {} -- active pack tables
M.unknown = {} -- { name = string, suggestion = string? }[]
M.invalid = nil -- message when `languages` is not a list of strings
M.tools = nil -- merged contributions of the active packs (M.merge)
M.user_dir = vim.fs.joinpath(vim.fn.stdpath("config"), "user", "languages")
M.user_files = {} -- user pack name -> file
M.errors = {} -- pack name -> message, for user packs that failed to load
local cache = {}

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.WARN, { title = "CodeArt" })
end

local function is_list_of_strings(v)
  if type(v) ~= "table" or not vim.islist(v) then
    return false
  end
  for _, item in ipairs(v) do
    if type(item) ~= "string" then
      return false
    end
  end
  return true
end

---Check a pack table. Returns a list of problems (empty when it is fine).
---@param pack any
---@param name? string the name the pack is loaded under
---@return string[]
function M.validate(pack, name)
  if type(pack) ~= "table" then
    return { "must return a table (got " .. type(pack) .. ")" }
  end
  local problems = {}
  local function bad(field, want)
    problems[#problems + 1] = string.format("`%s` must be %s", field, want)
  end
  local keys = vim.tbl_keys(pack)
  table.sort(keys, function(a, b)
    return tostring(a) < tostring(b)
  end)
  for _, key in ipairs(keys) do
    local v = pack[key]
    local kind = M.fields[key]
    if not kind then
      local s = type(key) == "string" and require("codeart.schema").suggest(key, vim.tbl_keys(M.fields)) or nil
      problems[#problems + 1] =
        string.format("unknown field `%s`%s", tostring(key), s and (" (did you mean `" .. s .. "`?)") or "")
    elseif kind == "string" and type(v) ~= "string" then
      bad(key, "a string")
    elseif kind == "function" and type(v) ~= "function" then
      bad(key, key == "dap" and "a function(dap)" or "a function")
    elseif kind == "specs" then
      if type(v) ~= "table" or not vim.islist(v) then
        bad(key, "a list of lazy.nvim specs")
      else
        for i, spec in ipairs(v) do
          if type(spec) ~= "table" or type(spec[1]) ~= "string" then
            bad(string.format("%s[%d]", key, i), 'a lazy.nvim spec like { "owner/repo" }')
          end
        end
      end
    elseif kind == "map_of_strings" then
      if type(v) ~= "table" then
        bad(key, "a table")
      else
        for k, item in pairs(v) do
          if type(k) ~= "string" or type(item) ~= "string" then
            bad(key, 'a table of strings, like { server = "plugin" }')
            break
          end
        end
      end
    elseif kind == "list" and not is_list_of_strings(v) then
      bad(key, "a list of strings")
    elseif kind == "needs" and type(v) ~= "string" and not is_list_of_strings(v) then
      bad(key, "a program name or a list of them")
    elseif kind == "map_of_lists" or kind == "map_of_tables" then
      if type(v) ~= "table" then
        bad(key, "a table")
      else
        for k, item in pairs(v) do
          if type(k) ~= "string" then
            bad(key, "a table with string keys")
            break
          elseif kind == "map_of_lists" and not is_list_of_strings(item) then
            bad(key .. "." .. k, "a list of strings")
          elseif kind == "map_of_tables" and type(item) ~= "table" then
            bad(key .. "." .. k, "a table")
          end
        end
      end
    elseif kind == "commands" then
      if type(v) ~= "table" then
        bad(key, "a table")
      else
        for k, item in pairs(v) do
          if
            type(k) ~= "string"
            or not k:match("^%u[%w]*$")
            or type(item) ~= "table"
            or type(item[1]) ~= "function"
          then
            bad(key, 'a table like { MyCommand = { function(opts) end, desc = "..." } }')
            break
          end
        end
      end
    elseif kind == "run" then
      if type(v) ~= "table" or not vim.islist(v) then
        bad(key, "a list of run templates")
      else
        for i, e in ipairs(v) do
          local ok = type(e) == "table"
            and type(e.name) == "string"
            and (type(e.cmd) == "table" or type(e.cmd) == "string" or type(e.cmd) == "function")
            and (e.root == nil or type(e.root) == "table" or type(e.root) == "function")
            and (e.filetypes == nil or is_list_of_strings(e.filetypes))
            and (e.tags == nil or is_list_of_strings(e.tags))
            and (e.when == nil or type(e.when) == "function")
          if not ok then
            bad(
              string.format("run[%d]", i),
              'a template like { name = "make", cmd = { "make" }, root = { "Makefile" } }'
            )
          end
        end
      end
    elseif kind == "mason" then
      if type(v) ~= "table" or not vim.islist(v) then
        bad(key, "a list")
      else
        for i, e in ipairs(v) do
          local ok = type(e) == "string"
            or (
              type(e) == "table"
              and type(e[1]) == "string"
              and (e.needs == nil or type(e.needs) == "string" or is_list_of_strings(e.needs))
            )
          if not ok then
            bad(string.format("mason[%d]", i), 'a package name or { "name", needs = "program" }')
          end
        end
      end
    end
  end
  if name and type(pack.name) == "string" and pack.name ~= name then
    problems[#problems + 1] = string.format("`name` is %q but the file is %s.lua", pack.name, name)
  end
  return problems
end

---Find user packs in <config>/user/languages/*.lua and update M.available.
function M.scan_user()
  M.user_files = {}
  if vim.uv.fs_stat(M.user_dir) then
    for file, kind in vim.fs.dir(M.user_dir) do
      local pack = file:match("^(.+)%.lua$")
      if pack and (kind == "file" or kind == "link") then
        M.user_files[pack] = vim.fs.joinpath(M.user_dir, file)
      end
    end
  end
  local all = vim.deepcopy(M.builtin)
  for pack in pairs(M.user_files) do
    if not vim.tbl_contains(all, pack) then
      all[#all + 1] = pack
    end
  end
  table.sort(all)
  M.available = all
  return M.user_files
end

---Load a pack by name: a user pack (<config>/user/languages/<name>.lua) first,
---then a built-in one. Returns nil for unknown names and for user packs
---that fail to load or validate (with M.errors[name] set) when there is no
---built-in pack to fall back to.
---@param name string
---@return table?
function M.get(name)
  if cache[name] ~= nil then
    return cache[name] or nil
  end
  local pack
  local file = M.user_files[name]
  if file then
    local ok, result = pcall(dofile, file)
    local problems = ok and M.validate(result, name) or { tostring(result) }
    if #problems == 0 then
      pack = result
      pack.name = pack.name or name
      pack.user = true
    else
      M.errors[name] = string.format(
        "Language pack %s (%s) has problems and is %s:\n- %s",
        name,
        vim.fn.fnamemodify(file, ":~"),
        vim.tbl_contains(M.builtin, name) and "ignored; using the built-in pack" or "skipped",
        table.concat(problems, "\n- ")
      )
    end
  end
  if not pack and vim.tbl_contains(M.builtin, name) then
    pack = require("codeart.languages." .. name)
  end
  cache[name] = pack or false
  return pack
end

---Suggest a pack for an unknown name (alias or close spelling).
---@param name string
---@return string?
function M.suggest(name)
  local lower = name:lower()
  if vim.tbl_contains(M.available, lower) then
    return lower
  end
  return require("codeart.schema").suggest(name, M.available)
end

---Validate a `languages` value.
---@param list any the user's value (nil = default)
---@return string[] names, { name: string, suggestion: string? }[] unknown, string? invalid
function M.resolve(list)
  if list == nil then
    list = M.default
  end
  if type(list) == "string" then
    list = { list }
  end
  if type(list) ~= "table" then
    return vim.deepcopy(M.default),
      {},
      string.format(
        "`languages` must be a list of pack names like { %s } (got %s). Using { %s }.",
        table.concat(
          vim.tbl_map(function(n)
            return string.format("%q", n)
          end, M.available),
          ", "
        ),
        type(list),
        table.concat(
          vim.tbl_map(function(n)
            return string.format("%q", n)
          end, M.default),
          ", "
        )
      )
  end
  local names, unknown, seen = {}, {}, {}
  for _, name in ipairs(list) do
    if type(name) ~= "string" then
      unknown[#unknown + 1] = { name = vim.inspect(name) }
    elseif not seen[name] then
      seen[name] = true
      local canonical = name
      if not vim.tbl_contains(M.available, name) and M.aliases[name:lower()] then
        canonical = M.aliases[name:lower()]
      end
      if vim.tbl_contains(names, canonical) then
      -- already listed under another name
      elseif M.get(canonical) then
        names[#names + 1] = canonical
      elseif not M.errors[canonical] then
        unknown[#unknown + 1] = { name = name, suggestion = M.suggest(name) }
      end
    end
  end
  return names, unknown, nil
end

---One message for unknown pack names, or nil.
---@return string?
function M.message(unknown, invalid)
  if invalid then
    return invalid
  end
  if not unknown or #unknown == 0 then
    return nil
  end
  local parts = {}
  for _, u in ipairs(unknown) do
    local s = string.format("%q", u.name)
    if u.suggestion then
      s = s .. string.format(" (did you mean %q?)", u.suggestion)
    end
    parts[#parts + 1] = s
  end
  return string.format(
    "Unknown language pack%s in `languages`: %s. Available packs: %s. Skipped; see :CodeArtLanguages.",
    #unknown > 1 and "s" or "",
    table.concat(parts, ", "),
    table.concat(M.available, ", ")
  )
end

local function add_unique(list, items)
  for _, item in ipairs(items or {}) do
    if not vim.tbl_contains(list, item) then
      list[#list + 1] = item
    end
  end
end

---Normalise a mason entry to { name = string, needs = string[] }.
function M.mason_entry(entry)
  if type(entry) == "string" then
    return { name = entry, needs = {} }
  end
  local needs = entry.needs or {}
  if type(needs) == "string" then
    needs = { needs }
  end
  return { name = entry[1] or entry.name, needs = needs }
end

---Merge the contributions of several packs.
---@param packs table[]
function M.merge(packs)
  local t = {
    lsp = {},
    lsp_config = {},
    lsp_exclude = {},
    formatters_by_ft = {},
    formatters = {},
    linters_by_ft = {},
    treesitter = {},
    dap = {},
    test = {},
    test_plugins = {},
    plugins = {},
    lsp_managed = {},
    mason = {},
  }
  local mason_seen = {}
  for _, pack in ipairs(packs) do
    add_unique(t.lsp, pack.lsp)
    add_unique(t.lsp_exclude, pack.lsp_exclude)
    add_unique(t.treesitter, pack.treesitter)
    for server, cfg in pairs(pack.lsp_config or {}) do
      t.lsp_config[server] = vim.tbl_deep_extend("force", t.lsp_config[server] or {}, cfg)
    end
    for ft, list in pairs(pack.formatters_by_ft or {}) do
      t.formatters_by_ft[ft] = vim.deepcopy(list)
    end
    for name, def in pairs(pack.formatters or {}) do
      t.formatters[name] = vim.deepcopy(def)
    end
    for ft, list in pairs(pack.linters_by_ft or {}) do
      t.linters_by_ft[ft] = vim.deepcopy(list)
    end
    if type(pack.dap) == "function" then
      t.dap[#t.dap + 1] = { name = pack.name, setup = pack.dap }
    end
    if type(pack.test) == "function" then
      t.test[#t.test + 1] = { name = pack.name, adapter = pack.test }
    end
    for _, spec in ipairs(pack.test_plugins or {}) do
      t.test_plugins[#t.test_plugins + 1] = spec
    end
    for _, spec in ipairs(pack.plugins or {}) do
      t.plugins[#t.plugins + 1] = spec
    end
    for server, plugin in pairs(pack.lsp_managed or {}) do
      t.lsp_managed[server] = plugin
      add_unique(t.lsp_exclude, { server })
    end
    for _, entry in ipairs(pack.mason or {}) do
      local e = M.mason_entry(entry)
      if not mason_seen[e.name] then
        mason_seen[e.name] = true
        t.mason[#t.mason + 1] = e
      end
    end
  end
  return t
end

---Validate `values.languages`, merge the active packs and register
---:CodeArtLanguages. Called from user_config.setup() before any plugin loads.
---@param values table merged settings
function M.setup(values)
  cache, M.errors = {}, {}
  M.scan_user()
  local names, unknown, invalid = M.resolve(values.languages)
  M.names, M.unknown, M.invalid = names, unknown, invalid
  M.packs = vim.tbl_map(M.get, names)
  M.tools = M.merge(M.packs)
  for _, pack in ipairs(M.packs) do
    if type(pack.filetype) == "table" then
      local ok, err = pcall(vim.filetype.add, pack.filetype)
      if not ok then
        vim.schedule(function()
          notify(string.format("Language pack %s: `filetype` failed: %s", pack.name, err))
        end)
      end
    end
  end
  values.languages = vim.deepcopy(names)
  for _, pack in ipairs(M.packs) do
    for cmd, def in pairs(type(pack.commands) == "table" and pack.commands or {}) do
      if type(def) == "table" and type(def[1]) == "function" then
        pcall(vim.api.nvim_create_user_command, cmd, def[1], {
          nargs = def.nargs or "*",
          complete = def.complete,
          desc = def.desc,
        })
      end
    end
  end

  local msgs = {}
  local msg = M.message(unknown, invalid)
  if msg then
    msgs[#msgs + 1] = msg
  end
  for _, name in ipairs(M.available) do
    if M.errors[name] then
      msgs[#msgs + 1] = M.errors[name]
    end
  end
  if #msgs > 0 then
    vim.schedule(function()
      notify(table.concat(msgs, "\n"))
    end)
  end

  vim.api.nvim_create_user_command("CodeArtLanguages", function(opts)
    require("codeart.languages.install").command(opts.args)
  end, {
    nargs = "?",
    complete = function()
      return { "install" }
    end,
    desc = "Show the language packs and their tools (`install` installs what is missing)",
  })

  require("codeart.languages.install").setup(values)
  return M.tools
end

---Merged tools of the active packs (empty before setup()).
function M.get_tools()
  return M.tools or M.merge({})
end

---lazy.nvim specs from the language packs, for lua/codeart/plugins.lua.
---Every built-in pack's specs are always listed (turned off with
---`enabled = false` when the pack is not active, or for test_plugins when
---neotest is disabled) so lazy-lock.json keeps their entries whatever packs
---you use. User packs add their specs only while active.
---A pack spec may set `disable_plugin = "<flag>"`; that flag under
---`disable_plugins` turns the plugin off. The field is stripped before
---lazy.nvim sees the spec.
---@param neotest_on boolean
---@return table[]
function M.plugin_specs(neotest_on)
  local disable = require("codeart.settings").disable_plugins
  local specs, seen = {}, {}
  local function add(list, on)
    for _, spec in ipairs(list or {}) do
      local name = spec[1]
      local flag = spec.disable_plugin
      local want = on and spec.enabled ~= false and not (flag and disable[flag])
      local s = seen[name]
      if s then
        -- The same plugin in two packs: on when either wants it.
        s.enabled = s.enabled or want
      else
        s = vim.deepcopy(spec)
        s.enabled = want
        s.disable_plugin = nil
        seen[name] = s
        specs[#specs + 1] = s
      end
    end
  end
  for _, name in ipairs(M.builtin) do
    local pack = require("codeart.languages." .. name)
    -- A user pack with the same name replaces the built-in one.
    local active = vim.tbl_contains(M.names, name) and not (M.get(name) or {}).user
    add(pack.plugins, active)
    add(pack.test_plugins, active and neotest_on)
  end
  for _, pack in ipairs(M.packs) do
    if pack.user then
      add(pack.plugins, true)
      add(pack.test_plugins, neotest_on)
    end
  end
  return specs
end

return M
