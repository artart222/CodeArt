-- Language packs: one setting turns on everything a language needs.
--
--   languages = { "python", "web", "lua" }   -- in codeart_settings.lua
--
-- Each pack in lua/codeart/languages/<name>.lua is a plain table that lists
-- the language servers, formatters, linters, treesitter parsers, debug
-- adapter and Mason packages for that language. This module validates the
-- user's list, merges the active packs, and hands the result to the plugin
-- configs (conform, nvim-lint, nvim-treesitter, mason-lspconfig, nvim-dap)
-- and to the installer (lua/codeart/languages/install.lua).
--
-- Pack fields (all optional except name):
--   name             string, the name used in `languages`
--   description      string, shown by :CodeArtLanguages and :checkhealth
--   filetypes        string[], the filetypes the pack is for
--   lsp              string[], server names (nvim-lspconfig / vim.lsp.config)
--   lsp_config       table<string, vim.lsp.Config>, defaults for those servers
--   lsp_exclude      string[], Mason packages mason-lspconfig must not start
--                    as a language server (e.g. stylua, used as a formatter)
--   formatters_by_ft table<string, string[]>, conform.nvim formatters
--   formatters       table<string, table>, conform.nvim formatter overrides
--   linters_by_ft    table<string, string[]>, nvim-lint linters
--   treesitter       string[], nvim-treesitter parsers
--   dap              fun(dap), sets up debug adapters and configurations
--   mason            (string | { [1]: string, needs: string | string[] })[]
--                    Mason packages; `needs` is a program that must be on
--                    PATH to install or run it (any of a list is enough)
--
-- User settings always win: config.conform, config.lint,
-- config.treesitter.ensure_installed, config.lsp and dap configurations you
-- define yourself are applied over (or next to) what the packs set.

local M = {}

-- Packs shipped with CodeArt, in the order :CodeArtLanguages lists them.
M.available = { "lua", "python", "web" }

-- Used when `languages` is missing from codeart_settings.lua (see defaults.lua).
M.default = { "lua" }

-- Names people are likely to try, mapped to the pack that covers them.
M.aliases = {
  javascript = "web",
  js = "web",
  typescript = "web",
  ts = "web",
  html = "web",
  css = "web",
  json = "web",
  node = "web",
  py = "python",
  python3 = "python",
  luajit = "lua",
}

-- Filled by setup().
M.names = {} -- active pack names, in the user's order, without duplicates
M.packs = {} -- active pack tables
M.unknown = {} -- { name = string, suggestion = string? }[]
M.invalid = nil -- message when `languages` is not a list of strings
M.tools = nil -- merged contributions of the active packs (M.merge)

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.WARN, { title = "CodeArt" })
end

---Load a shipped pack by name. Returns nil for unknown names.
---@param name string
---@return table?
function M.get(name)
  if not vim.tbl_contains(M.available, name) then
    return nil
  end
  return require("codeart.languages." .. name)
end

---Suggest a pack for an unknown name (alias or close spelling).
---@param name string
---@return string?
function M.suggest(name)
  local lower = name:lower()
  if vim.tbl_contains(M.available, lower) then
    return lower
  end
  if M.aliases[lower] then
    return M.aliases[lower]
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
      if M.get(name) then
        names[#names + 1] = name
      else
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
  local names, unknown, invalid = M.resolve(values.languages)
  M.names, M.unknown, M.invalid = names, unknown, invalid
  M.packs = vim.tbl_map(M.get, names)
  M.tools = M.merge(M.packs)
  values.languages = vim.deepcopy(names)

  local msg = M.message(unknown, invalid)
  if msg then
    vim.schedule(function()
      notify(msg)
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

return M
