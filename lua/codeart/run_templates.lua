-- Run and build templates from the language packs (the `run` pack field),
-- turned into one overseer.nvim template provider ("codeart").
--
-- Each pack lists entries like:
--
--   run = {
--     { name = "dotnet build", cmd = { "dotnet", "build" }, root = { "*.sln", "*.csproj" }, tags = { "BUILD" } },
--     { name = "python $FILE", cmd = { "python3", "$FILE" }, filetypes = { "python" }, tags = { "RUN" } },
--   }
--
-- Entry fields:
--   name       string, shown in the task list; $FILE becomes the file's name
--   cmd        string[] (no shell), string (run by the shell) or
--              fun(ctx): string[]|string. In a list or string, $FILE is the
--              current file, $STEM that path without its extension, $ROOT the
--              project folder and $DIRNAME the project folder's name
--   root       string[] file or folder names that mark the project (globs
--              like "*.csproj" work), looked for upward from the current
--              file; or fun(ctx): string|nil returning the folder. Without
--              `root` the entry is for the current file only
--   outermost  boolean, use the outermost match of `root` (CMake)
--   filetypes  string[], only for files of these filetypes
--   when       fun(ctx): boolean, an extra condition
--   needs      string|string[], programs that must be on PATH (default: the
--              first word of a list `cmd`)
--   cwd        "root" (default when `root` is set) or "file" (the file's folder)
--   tags       string[], overseer tags: "BUILD" is what :CodeArtBuild runs
--   desc       string, shown next to the name
--
-- ctx = { file, filetype, dir, root, is_win }. Templates from every pack
-- (built-in and your own packs) are offered, whether
-- or not the pack is in `languages`: they cost nothing until a project
-- matches.

local M = {}

M.is_win = vim.fn.has("win32") == 1

local function list(v)
  if v == nil then
    return {}
  end
  return type(v) == "table" and v or { v }
end

---A function(name) that matches file names against `names` (globs allowed).
function M.matcher(names)
  local exact, globs = {}, {}
  for _, n in ipairs(names) do
    if n:find("[%*%?%[]") then
      globs[#globs + 1] = vim.glob.to_lpeg(n)
    else
      exact[n] = true
    end
  end
  return function(name)
    if exact[name] then
      return true
    end
    for _, g in ipairs(globs) do
      if g:match(name) then
        return true
      end
    end
    return false
  end
end

---The folder that holds one of `names`, upward from `dir` (nearest first,
---or the outermost one).
---@return string? dir, string? marker
function M.find_root(names, dir, outermost)
  local match = M.matcher(names)
  local found = vim.fs.find(function(name)
    return match(name)
  end, { upward = true, path = dir, limit = outermost and math.huge or 1 })
  local f = found[outermost and #found or 1]
  if not f then
    return nil
  end
  return vim.fs.dirname(f), f
end

---True when `root` has an entry matching one of `names`.
function M.has(root, names)
  if not root then
    return false
  end
  local match = M.matcher(list(names))
  for name in vim.fs.dir(root) do
    if match(name) then
      return true
    end
  end
  return false
end

local function expand(s, ctx)
  local file = ctx.file or ""
  local stem = file ~= "" and vim.fn.fnamemodify(file, ":r") or ""
  local root = ctx.root or ""
  return (
    s:gsub("%$(%u+)", function(var)
      if var == "FILE" then
        return file
      elseif var == "STEM" then
        return stem
      elseif var == "ROOT" then
        return root
      elseif var == "DIRNAME" then
        return root ~= "" and vim.fs.basename(root) or ""
      end
    end)
  )
end

local function uses_file(entry)
  local function check(s)
    return type(s) == "string" and (s:find("$FILE", 1, true) or s:find("$STEM", 1, true)) ~= nil
  end
  if check(entry.cmd) or check(entry.name) then
    return true
  end
  if type(entry.cmd) == "table" then
    for _, a in ipairs(entry.cmd) do
      if check(a) then
        return true
      end
    end
  end
  return false
end

local function runnable(program)
  if program:find("[/\\]") then
    return vim.uv.fs_stat(program) ~= nil
  end
  return vim.fn.executable(program) == 1
end

---Turn one pack entry into an overseer template for `ctx`, or nil when it
---does not apply here.
---@param entry table
---@param ctx table { file, filetype, dir }
---@return table? template
function M.template(entry, ctx)
  ctx = vim.tbl_extend("force", {}, ctx, { is_win = M.is_win })
  if entry.filetypes and not vim.tbl_contains(entry.filetypes, ctx.filetype) then
    return nil
  end
  local needs_file = uses_file(entry)
  if needs_file and (ctx.file == nil or ctx.file == "") then
    return nil
  end
  if entry.root then
    local root
    if type(entry.root) == "function" then
      root = entry.root(ctx)
    else
      root = M.find_root(entry.root, ctx.dir, entry.outermost)
    end
    if not root then
      return nil
    end
    ctx.root = root
  end
  if entry.when and not entry.when(ctx) then
    return nil
  end
  local cmd = entry.cmd
  if type(cmd) == "function" then
    cmd = cmd(ctx)
  end
  if cmd == nil then
    return nil
  end
  if type(cmd) == "table" then
    cmd = vim.tbl_map(function(a)
      return expand(a, ctx)
    end, cmd)
  else
    cmd = expand(cmd, ctx)
  end
  local needs = entry.needs and list(entry.needs) or (type(cmd) == "table" and { cmd[1] } or {})
  for _, program in ipairs(needs) do
    if not runnable(expand(program, ctx)) then
      return nil
    end
  end
  local cwd
  if entry.cwd == "file" or not ctx.root then
    cwd = ctx.file and ctx.file ~= "" and vim.fs.dirname(ctx.file) or ctx.dir
  else
    cwd = ctx.root
  end
  local name = entry.name
  if needs_file then
    local base, stem = vim.fs.basename(ctx.file), vim.fn.fnamemodify(ctx.file, ":t:r")
    name = name
      :gsub("%$FILE", function()
        return base
      end)
      :gsub("%$STEM", function()
        return stem
      end)
  end
  name = expand(name, ctx)
  return {
    name = name,
    desc = entry.desc,
    tags = entry.tags,
    builder = function()
      return { cmd = cmd, cwd = cwd, name = name }
    end,
  }
end

---Every pack (built-in and the user's) with its `run` entries.
---@return { pack: string, entries: table[] }[]
function M.pack_entries()
  local languages = require("codeart.languages")
  local out = {}
  for _, name in ipairs(languages.available) do
    local pack = languages.get(name)
    if pack and type(pack.run) == "table" and #pack.run > 0 then
      out[#out + 1] = { pack = name, entries = pack.run }
    end
  end
  return out
end

---The templates for overseer's search `opts` (dir, filetype and the file
---CodeArt adds as codeart_file).
function M.generate(opts)
  local file = opts.codeart_file
  if file == nil then
    file = vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) or ""
  end
  local ctx = { file = file, filetype = opts.filetype or "", dir = opts.dir }
  local ret, seen = {}, {}
  for _, p in ipairs(M.pack_entries()) do
    for _, entry in ipairs(p.entries) do
      local ok, tmpl = pcall(M.template, entry, ctx)
      if ok and tmpl and not seen[tmpl.name] then
        seen[tmpl.name] = true
        ret[#ret + 1] = tmpl
      elseif not ok then
        vim.notify(
          string.format("Run template %q of the %s pack failed: %s", tostring(entry.name), p.pack, tmpl),
          vim.log.levels.WARN,
          { title = "CodeArt" }
        )
      end
    end
  end
  return ret
end

---Register the provider with overseer.
function M.register(overseer)
  overseer.register_template({
    name = "codeart",
    generator = function(opts, cb)
      cb(M.generate(opts))
    end,
  })
end

return M
