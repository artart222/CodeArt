-- Generates the leader key map tables in docs/keymaps.md from CodeArt's real
-- key maps (which-key groups and the maps Neovim reports).
--
-- Run from the repo root after plugins are installed:
--   nvim -l scripts/gen_keymaps.lua           # rewrite docs/keymaps.md
--   nvim -l scripts/gen_keymaps.lua --check   # exit 1 if the page is out of date
--
-- CodeArt is booted with its default settings in a throwaway sandbox (a copy
-- of this checkout as XDG_CONFIG_HOME/<app name>, its own state and cache).
-- Plugins are read from the current data dir, like scripts/ci/settings_test.lua.
-- Terminal maps that depend on installed programs (node, lazygit, ...) are
-- always listed, so the output is the same on every machine.
--
-- docs/keymaps.md holds the generated blocks between marker comments:
--   <!-- keymaps:overview -->      ... <!-- /keymaps:overview -->
--   <!-- keymaps:<leader>b -->     ... <!-- /keymaps:<leader>b -->   (one per group)
-- Text outside the markers is written by hand and kept as is.

local uv = vim.uv
local ROOT = vim.env.CODEART_ROOT or vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
local DOC = vim.fs.joinpath(ROOT, "docs", "keymaps.md")
local CHECK = vim.tbl_contains(_G.arg or {}, "--check")
local APPNAME = (vim.env.NVIM_APPNAME and vim.env.NVIM_APPNAME ~= "") and vim.env.NVIM_APPNAME or "nvim"
local CONFIG_PATHS = { "init.lua", "lua", "colors", "user_settings.example.lua", "lazy-lock.json", ".gitignore" }

local function read(path)
  local fd = io.open(path, "rb")
  if not fd then
    return nil
  end
  local s = fd:read("*a")
  fd:close()
  return s
end

local function write(path, content)
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  local fd = assert(io.open(path, "wb"))
  fd:write(content)
  fd:close()
end

local function die(msg)
  io.stderr:write("gen_keymaps: " .. msg .. "\n")
  os.exit(1)
end

-- Sandbox with a copy of the config files.
local TMP = vim.fn.tempname()
local CONFIG = vim.fs.joinpath(TMP, "config", APPNAME)
for _, rel in ipairs(CONFIG_PATHS) do
  local from = vim.fs.joinpath(ROOT, rel)
  local stat = uv.fs_stat(from)
  if stat and stat.type == "file" then
    write(vim.fs.joinpath(CONFIG, rel), read(from))
  elseif stat then
    for name, kind in vim.fs.dir(from, { depth = 20 }) do
      if kind == "file" then
        write(vim.fs.joinpath(CONFIG, rel, name), read(vim.fs.joinpath(from, name)))
      end
    end
  end
end

-- Before the config loads: quiet notifications and pretend the optional
-- terminal programs are installed.
local HOOK = [[lua vim.notify = function() end
local programs = { node = true, ncdu = true, htop = true, python3 = true, python = true, ranger = true, lazygit = true }
local executable = vim.fn.executable
vim.fn.executable = function(name) if programs[name] then return 1 end return executable(name) end]]

-- After startup: load which-key, wait for its maps, dump groups and maps.
local PROBE = [=[
local out = vim.env.CODEART_GEN_OUT
local R = { groups = {}, maps = {} }
local function leader(lhs)
  lhs = vim.fn.keytrans(vim.keycode(lhs))
  return (lhs:gsub("^<Space>", "<leader>"))
end
local function collect()
  for _, m in ipairs(require("which-key.config").mappings) do
    if m.group and m.lhs and m.desc then
      table.insert(R.groups, { lhs = leader(m.lhs), desc = m.desc })
    end
  end
  for _, mode in ipairs({ "n", "x" }) do
    for _, m in ipairs(vim.api.nvim_get_keymap(mode)) do
      local lhs = leader(m.lhs)
      if lhs:find("^<leader>.") and m.desc and m.desc ~= "" then
        table.insert(R.maps, { lhs = lhs, mode = mode, desc = m.desc })
      end
    end
  end
end
local tries = 0
local function poll()
  tries = tries + 1
  if vim.fn.maparg("<leader>nt", "n") ~= "" or tries > 200 then
    local ok, err = pcall(collect)
    R.error = not ok and tostring(err) or nil
    vim.fn.writefile({ vim.json.encode(R) }, out)
    vim.cmd("qa!")
  else
    vim.defer_fn(poll, 50)
  end
end
vim.defer_fn(function()
  pcall(function() require("lazy").load({ plugins = { "which-key.nvim" } }) end)
  poll()
end, 50)
]=]

local probe = vim.fs.joinpath(TMP, "probe.lua")
local outfile = vim.fs.joinpath(TMP, "out.json")
write(probe, PROBE)
local res = vim
  .system({ vim.v.progpath, "--headless", "--cmd", HOOK, "-c", "luafile " .. probe }, {
    text = true,
    env = {
      XDG_CONFIG_HOME = vim.fs.joinpath(TMP, "config"),
      XDG_STATE_HOME = vim.fs.joinpath(TMP, "state"),
      XDG_CACHE_HOME = vim.fs.joinpath(TMP, "cache"),
      NVIM_APPNAME = APPNAME,
      CODEART_GEN_OUT = outfile,
    },
  })
  :wait(120000)
local json = read(outfile)
vim.fn.delete(TMP, "rf")
if not json then
  die("CodeArt wrote no result (exit " .. tostring(res.code) .. "):\n" .. (res.stderr or ""))
end
local data = vim.json.decode(json)
if data.error then
  die("probe failed: " .. data.error)
end
if #data.maps == 0 then
  die("no leader maps found; are the plugins installed?")
end

-- Groups by prefix.
local group_name = {}
for _, g in ipairs(data.groups) do
  group_name[g.lhs] = g.desc
end

local MODE = { n = "Normal", x = "Visual" }

-- Merge the same key and description in several modes into one row.
local rows, by_key = {}, {}
for _, m in ipairs(data.maps) do
  local key = m.lhs .. "\0" .. m.desc
  if by_key[key] then
    by_key[key].modes[m.mode] = true
  else
    by_key[key] = { lhs = m.lhs, desc = m.desc, modes = { [m.mode] = true } }
    table.insert(rows, by_key[key])
  end
end

local function sort_key(lhs)
  -- Case-insensitive, lowercase before uppercase for the same letter.
  return lhs:lower() .. "\0" .. lhs:gsub("%a", function(c)
    return c == c:lower() and "0" or "1"
  end)
end
table.sort(rows, function(a, b)
  if a.lhs ~= b.lhs then
    return sort_key(a.lhs) < sort_key(b.lhs)
  end
  return (a.modes.n and 0 or 1) < (b.modes.n and 0 or 1)
end)

local function modes(r)
  local list = {}
  for _, m in ipairs({ "n", "x" }) do
    if r.modes[m] then
      table.insert(list, MODE[m])
    end
  end
  return table.concat(list, ", ")
end

local function escape(s)
  return (s:gsub("|", "\\|"))
end

local function table_for(list, with_mode)
  local out = {}
  if with_mode then
    table.insert(out, "| Keys | Mode | Action |")
    table.insert(out, "|------|------|--------|")
  else
    table.insert(out, "| Keys | Action |")
    table.insert(out, "|------|--------|")
  end
  for _, r in ipairs(list) do
    if with_mode then
      table.insert(out, ("| `%s` | %s | %s |"):format(r.lhs, modes(r), escape(r.desc)))
    else
      table.insert(out, ("| `%s` | %s |"):format(r.lhs, escape(r.desc)))
    end
  end
  return out
end

local function needs_mode(list)
  for _, r in ipairs(list) do
    if not (r.modes.n and not r.modes.x) then
      return true
    end
  end
  return false
end

-- Top-level groups (<leader> + one key) and maps outside any group.
local top_groups, singles = {}, {}
for lhs, name in pairs(group_name) do
  if vim.fn.strcharlen(lhs) == #"<leader>" + 1 then
    table.insert(top_groups, { lhs = lhs, desc = name })
  end
end
table.sort(top_groups, function(a, b)
  return sort_key(a.lhs) < sort_key(b.lhs)
end)

local blocks = {}

-- Overview: every group and the maps that are not in a group.
local overview = { "| Keys | Group or action |", "|------|--------|" }
local in_group = {}
for _, g in ipairs(top_groups) do
  for _, r in ipairs(rows) do
    if vim.startswith(r.lhs, g.lhs) then
      in_group[r] = true
    end
  end
end
local overview_rows = {}
for _, g in ipairs(top_groups) do
  table.insert(overview_rows, { lhs = g.lhs, text = "**" .. g.desc .. "** (group)" })
end
for _, r in ipairs(rows) do
  if not in_group[r] then
    local m = modes(r)
    table.insert(overview_rows, { lhs = r.lhs, text = escape(r.desc) .. (m ~= "Normal" and " (" .. m .. ")" or "") })
  end
end
table.sort(overview_rows, function(a, b)
  return sort_key(a.lhs) < sort_key(b.lhs)
end)
for _, r in ipairs(overview_rows) do
  table.insert(overview, ("| `%s` | %s |"):format(r.lhs, r.text))
end
blocks.overview = overview

-- One block per top-level group; nested groups get their own small table.
for _, g in ipairs(top_groups) do
  local direct, nested, nested_order = {}, {}, {}
  for _, r in ipairs(rows) do
    if vim.startswith(r.lhs, g.lhs) then
      local sub
      for lhs in pairs(group_name) do
        if lhs ~= g.lhs and vim.startswith(lhs, g.lhs) and vim.startswith(r.lhs, lhs) and r.lhs ~= lhs then
          if not sub or #lhs > #sub then
            sub = lhs
          end
        end
      end
      if sub then
        if not nested[sub] then
          nested[sub] = {}
          table.insert(nested_order, sub)
        end
        table.insert(nested[sub], r)
      else
        table.insert(direct, r)
      end
    end
  end
  table.sort(nested_order, function(a, b)
    return sort_key(a) < sort_key(b)
  end)
  local block = table_for(direct, needs_mode(direct))
  for _, sub in ipairs(nested_order) do
    table.insert(block, "")
    table.insert(block, ("**`%s` %s**"):format(sub, group_name[sub]))
    table.insert(block, "")
    vim.list_extend(block, table_for(nested[sub], needs_mode(nested[sub])))
  end
  blocks[g.lhs] = block
end

-- Splice the blocks into the page.
local doc = read(DOC) or die("cannot read " .. DOC)
local used = {}
local new = doc:gsub("(<!%-%- keymaps:(.-) %-%->\n).-(<!%-%- /keymaps:%2 %-%->)", function(open, id, close)
  local block = blocks[id]
  if not block then
    die("docs/keymaps.md has a block for " .. id .. " but CodeArt has no such group")
  end
  used[id] = true
  return open .. "\n" .. table.concat(block, "\n") .. "\n\n" .. close
end)
for id in pairs(blocks) do
  if not used[id] then
    die(
      "docs/keymaps.md has no block for "
        .. id
        .. "; add <!-- keymaps:"
        .. id
        .. " --> and <!-- /keymaps:"
        .. id
        .. " -->"
    )
  end
end

if CHECK then
  if new ~= doc then
    local diff = vim.diff(doc, new, { ctxlen = 1 })
    io.stderr:write("docs/keymaps.md is out of date. Run: nvim -l scripts/gen_keymaps.lua\n\n" .. (diff or "") .. "\n")
    os.exit(1)
  end
  print("docs/keymaps.md is up to date")
else
  if new ~= doc then
    write(DOC, new)
    print("updated docs/keymaps.md")
  else
    print("docs/keymaps.md is up to date")
  end
end
