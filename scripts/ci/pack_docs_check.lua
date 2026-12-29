-- Checks that the docs list every built-in language pack the way the code
-- defines it, in English and Persian:
--   docs/language-packs.md   a row per pack in the pack table, naming its
--                            language servers; every alias in the alias table
--   docs/running.md          at least one row per pack in the run table
--   docs/testing.md          a row per pack that has a test adapter
-- and the same files under docs/fa/. Also checks that M.builtin in
-- lua/codeart/languages/init.lua lists every pack file.
--
--   nvim -l scripts/ci/pack_docs_check.lua      # exit 1 and a list of problems
--
-- No plugins needed; the packs are plain Lua tables.

local ROOT = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h:h")
package.path = vim.fs.joinpath(ROOT, "lua", "?.lua")
  .. ";"
  .. vim.fs.joinpath(ROOT, "lua", "?", "init.lua")
  .. ";"
  .. package.path

-- `nvim -l` still puts the user's config on 'runtimepath', and Neovim's
-- loader searches 'runtimepath' before package.path. When that config is
-- another CodeArt checkout (an older release, say), require() would load its
-- packs instead of this one's, so put this checkout first.
vim.opt.rtp:prepend(ROOT)

local languages = require("codeart.languages")
local problems = {}
local function problem(fmt, ...)
  problems[#problems + 1] = string.format(fmt, ...)
end

local function read(rel)
  local fd = io.open(vim.fs.joinpath(ROOT, rel), "rb")
  if not fd then
    problem("%s is missing", rel)
    return ""
  end
  local s = fd:read("*a")
  fd:close()
  return s
end

-- Table rows as lists of trimmed cells.
local function rows(text)
  local out = {}
  for line in text:gmatch("[^\n]+") do
    if line:match("^|") and not line:match("^|%s*%-") then
      local cells = {}
      for cell in line:gsub("^|", ""):gsub("|%s*$", ""):gmatch("[^|]+") do
        cells[#cells + 1] = vim.trim(cell)
      end
      out[#out + 1] = { cells = cells, line = line }
    end
  end
  return out
end

-- Rows whose first cell is exactly `name`.
local function rows_for(text, name)
  local found = {}
  for _, r in ipairs(rows(text)) do
    if r.cells[1] == "`" .. name .. "`" then
      found[#found + 1] = r
    end
  end
  return found
end

-- Every pack file is in M.builtin.
local files = {}
for name, kind in vim.fs.dir(vim.fs.joinpath(ROOT, "lua", "codeart", "languages")) do
  local pack = name:match("^(.+)%.lua$")
  if kind == "file" and pack and not vim.tbl_contains({ "init", "install", "util", "intellij" }, pack) then
    files[#files + 1] = pack
    if not vim.tbl_contains(languages.builtin, pack) then
      problem("lua/codeart/languages/%s.lua is not in M.builtin", pack)
    end
  end
end
for _, name in ipairs(languages.builtin) do
  if not vim.tbl_contains(files, name) then
    problem("M.builtin lists %s, but lua/codeart/languages/%s.lua does not exist", name, name)
  end
end

for _, prefix in ipairs({ "docs/", "docs/fa/" }) do
  local packs_doc = read(prefix .. "language-packs.md")
  local running = read(prefix .. "running.md")
  local testing = read(prefix .. "testing.md")
  for _, name in ipairs(languages.builtin) do
    local pack = require("codeart.languages." .. name)
    local r = rows_for(packs_doc, name)
    if #r == 0 then
      problem("%slanguage-packs.md: no row for the %s pack", prefix, name)
    else
      for _, server in ipairs(pack.lsp or {}) do
        if not r[1].line:find(server, 1, true) then
          problem("%slanguage-packs.md: the %s row does not name its server %s", prefix, name, server)
        end
      end
    end
    if pack.run and #pack.run > 0 and #rows_for(running, name) == 0 then
      problem("%srunning.md: no run template row for the %s pack", prefix, name)
    end
    if pack.test and #rows_for(testing, name) == 0 then
      problem("%stesting.md: no adapter row for the %s pack", prefix, name)
    end
  end
  -- Every alias is in an alias table row that ends with its pack.
  for alias, target in pairs(languages.aliases) do
    local ok = false
    for _, row in ipairs(rows(packs_doc)) do
      if row.cells[#row.cells] == "`" .. target .. "`" and row.cells[1]:find("`" .. alias .. "`", 1, true) then
        ok = true
        break
      end
    end
    if not ok then
      problem("%slanguage-packs.md: alias `%s` (-> %s) is not in the alias table", prefix, alias, target)
    end
  end
end

if #problems > 0 then
  io.stderr:write("pack_docs_check: the docs do not match the packs:\n")
  for _, p in ipairs(problems) do
    io.stderr:write("- " .. p .. "\n")
  end
  os.exit(1)
end
io.stdout:write(string.format("pack docs match the %d built-in packs\n", #languages.builtin))
