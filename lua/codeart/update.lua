-- :CodeArtUpdate: update CodeArt and everything it installs, in order:
--
--   1. the CodeArt config itself: `git fetch` + fast-forward of the config
--      folder (never a merge, never overwriting your changes)
--   2. plugins: lazy.nvim restores the versions pinned in the updated
--      lazy-lock.json
--   3. Mason tools: installed packages are upgraded to their latest version
--   4. treesitter parsers: :TSUpdate
--
-- and ends with a summary: old -> new version, the commits pulled in, the
-- plugins that changed and the BREAKING lines from the CHANGELOG.
--
-- :CodeArtUpdate check only fetches and reports what an update would bring.
--
-- Local changes to tracked files stop the update before anything changes,
-- with the list of files and the ways out. :CodeArtUpdate stash opts in to
-- saving them first (a patch in stdpath("state")/codeart/backups/ and a git
-- stash), fast-forwarding and putting them back. If they conflict with the
-- update, the updated files are kept and the changes stay in the stash and
-- the patch, with instructions to restore them.
--
-- Network problems, local commits or a missing upstream are detected before
-- anything is touched.
--
-- Every update that moves the config saves a snapshot of where it was (the
-- last three are kept). :CodeArtUpdate rollback lists them and, after you
-- confirm, resets the config to that commit and its lazy-lock.json and syncs
-- the plugins again. It refuses on a dirty tree or with local commits.

local M = {}

local read_lock -- defined with the rollback snapshots below

M.backup_dir = vim.fs.joinpath(vim.fn.stdpath("state"), "codeart", "backups")

-- Snapshots for :CodeArtUpdate rollback: one JSON file per successful update
-- (the commit before it, its lazy-lock.json, the CodeArt version and the
-- time). Outside the config folder, so they never make the git tree dirty.
M.snapshot_dir = vim.fs.joinpath(vim.fn.stdpath("state"), "codeart", "update-snapshots")
M.max_snapshots = 3

-- Most commits listed in the summary.
M.max_commits = 20

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "CodeArt" })
end

---Show progress without adding to the notification history.
local function progress(msg)
  if #vim.api.nvim_list_uis() > 0 then
    vim.api.nvim_echo({ { "CodeArtUpdate: " .. msg } }, false, {})
    vim.cmd.redraw()
  end
end

---Run git in `root`. Never prompts for credentials.
---@return { code: integer, stdout: string, stderr: string }
local function git(root, args, timeout, env)
  local cmd = { "git" }
  vim.list_extend(cmd, args)
  local ok, res = pcall(function()
    return vim
      .system(cmd, {
        cwd = root,
        text = true,
        env = vim.tbl_extend("force", { GIT_TERMINAL_PROMPT = "0", GIT_ASKPASS = "", LC_ALL = "C" }, env or {}),
      })
      :wait(timeout or 30000)
  end)
  if not ok then
    return { code = -1, stdout = "", stderr = tostring(res) }
  end
  return { code = res.code, stdout = res.stdout or "", stderr = res.stderr or "" }
end

local function out(res)
  return vim.trim(res.stdout)
end

local function short(path)
  return vim.fn.fnamemodify(path, ":~")
end

---Explain a failed fetch or fast-forward.
local function explain(stderr)
  local s = stderr:lower()
  if s:find("could not resolve host") or s:find("unable to access") or s:find("could not read from remote") then
    return "Could not reach the remote. Check your internet connection and try again."
  elseif s:find("timed out") or s:find("timeout") then
    return "The connection timed out. Try again later."
  elseif s:find("not possible to fast%-forward") or s:find("diverg") then
    return "Your config has local commits that are not on the remote branch, so it cannot fast-forward."
  elseif s:find("would be overwritten") then
    return "An untracked file is in the way of a file the update adds. Move it away and try again."
  end
  return "git reported an error."
end

------------------------------------------------------------------------------
-- Versions, commits and the CHANGELOG
------------------------------------------------------------------------------

---Released version headings ("## [2.4.0] - ...") of a CHANGELOG, newest first.
---@param text string
---@return string[]
function M.changelog_versions(text)
  local versions = {}
  for line in (text or ""):gmatch("[^\n]+") do
    local v = line:match("^##%s+%[(%d+%.%d+%.%d+[%w%.%-]*)%]")
    if v then
      versions[#versions + 1] = v
    end
  end
  return versions
end

---Lines of `text` (the new CHANGELOG) that describe breaking changes newer
---than version `since`: bullets that say BREAKING and bullets under a
---"Breaking" heading. Stops at the heading of `since` (all of the file when
---`since` is nil or not found).
---@param text string
---@param since? string
---@return string[]
function M.breaking_lines(text, since)
  local lines, heading = {}, ""
  for line in (text or ""):gmatch("[^\n]*") do
    local v = line:match("^##%s+%[([^%]]+)%]")
    if v and since and v == since then
      break
    end
    if line:match("^##") then
      heading = line
    elseif line:match("^%s*[-*]%s") then
      if line:find("BREAKING", 1, true) or heading:lower():find("breaking", 1, true) then
        lines[#lines + 1] = vim.trim(line)
      end
    end
  end
  return lines
end

local function file_at(root, rev, path)
  local res = git(root, { "show", rev .. ":" .. path })
  return res.code == 0 and res.stdout or nil
end

---CodeArt version at `rev`: the newest released CHANGELOG heading, else the
---latest tag, else nil.
function M.version_at(root, rev)
  local v = M.changelog_versions(file_at(root, rev, "CHANGELOG.md"))[1]
  if v then
    return v
  end
  local tag = git(root, { "describe", "--tags", "--abbrev=0", rev })
  return tag.code == 0 and out(tag):gsub("^v", "") or nil
end

local function describe(root, rev)
  local v = M.version_at(root, rev)
  local sha = out(git(root, { "rev-parse", "--short", rev }))
  return v and string.format("%s (%s)", v, sha) or sha
end

---Commits in `range` as "sha subject", oldest last.
local function commits(root, range)
  local res = git(root, { "log", "--no-merges", "--format=%h %s", range })
  if res.code ~= 0 or out(res) == "" then
    return {}
  end
  return vim.split(out(res), "\n")
end

---Files with local changes to tracked files (staged or not).
---@return string[]
function M.changed_files(root)
  local res = git(root, { "status", "--porcelain", "--untracked-files=no" })
  local files = {}
  -- Not trimmed: porcelain lines start with a status column that may be a space.
  for line in (res.stdout or ""):gmatch("[^\n]+") do
    files[#files + 1] = line:sub(4)
  end
  return files
end

------------------------------------------------------------------------------
-- The steps after the git update (plugins, Mason, treesitter). Each returns
-- { ok = boolean, lines = string[] } for the summary. Tests replace them with
-- opts.steps.
------------------------------------------------------------------------------

M.steps = {}

---Commit of every installed lazy.nvim plugin: { name = commit }.
function M.plugin_revisions()
  local ok, config = pcall(require, "lazy.core.config")
  if not ok then
    return {}
  end
  local lgit = require("lazy.manage.git")
  local revs = {}
  for name, plugin in pairs(config.plugins) do
    if plugin.dir and vim.uv.fs_stat(plugin.dir) then
      local info = lgit.info(plugin.dir)
      revs[name] = info and info.commit or nil
    end
  end
  return revs
end

---Plugins whose commit differs: { "name abc1234 -> def5678" }, sorted.
function M.plugin_changes(before, after)
  local changed = {}
  for name, commit in pairs(after) do
    local old = before[name]
    if old == nil then
      changed[#changed + 1] = string.format("%s (new) %s", name, commit:sub(1, 7))
    elseif old ~= commit then
      changed[#changed + 1] = string.format("%s %s -> %s", name, old:sub(1, 7), commit:sub(1, 7))
    end
  end
  table.sort(changed)
  return changed
end

function M.steps.plugins()
  local ok, lazy = pcall(require, "lazy")
  if not ok then
    return { ok = false, lines = { "Plugins: lazy.nvim is not loaded; restart Neovim and run :Lazy restore" } }
  end
  local before = M.plugin_revisions()
  -- Re-read the lazy-lock.json the update may have changed (lazy.nvim
  -- caches it), then check out exactly the pinned versions. Unlike :Lazy
  -- update this never rewrites lazy-lock.json, so the clone stays clean.
  local lock = package.loaded["lazy.manage.lock"]
  if lock then
    lock._loaded = false
  end
  local done, err = pcall(lazy.restore, { wait = true, show = #vim.api.nvim_list_uis() > 0 })
  if not done then
    return { ok = false, lines = { "Plugins: :Lazy restore failed: " .. tostring(err) } }
  end
  local changed = M.plugin_changes(before, M.plugin_revisions())
  local lines = { #changed == 0 and "Plugins: no changes" or string.format("Plugins changed (%d):", #changed) }
  for _, c in ipairs(changed) do
    lines[#lines + 1] = "  " .. c
  end
  return { ok = true, lines = lines, changed = changed }
end

function M.steps.mason()
  local settings = package.loaded["codeart.settings"]
  if settings and settings.disable_plugins and settings.disable_plugins.mason then
    return { ok = true, lines = { "Mason: disabled, skipped" } }
  end
  pcall(function()
    require("lazy").load({ plugins = { "mason.nvim" } })
  end)
  local ok, registry = pcall(require, "mason-registry")
  if not ok then
    return { ok = true, lines = { "Mason: not installed, skipped" } }
  end
  local refreshed = false
  registry.refresh(function()
    refreshed = true
  end)
  vim.wait(120000, function()
    return refreshed
  end, 100)

  local pending, updated, failed = 0, {}, {}
  for _, pkg in ipairs(registry.get_installed_packages()) do
    local ok1, installed = pcall(pkg.get_installed_version, pkg)
    local ok2, latest = pcall(pkg.get_latest_version, pkg)
    if ok1 and ok2 and installed and latest and installed ~= latest then
      pending = pending + 1
      progress("updating " .. pkg.name .. " " .. installed .. " -> " .. latest)
      pkg:install({ version = latest }, function(success)
        vim.schedule(function()
          pending = pending - 1
          local line = string.format("  %s %s -> %s", pkg.name, installed, latest)
          table.insert(success and updated or failed, line)
        end)
      end)
    end
  end
  local finished = vim.wait(900000, function()
    return pending == 0
  end, 200)
  local lines =
    { #updated == 0 and "Mason tools: all up to date" or string.format("Mason tools updated (%d):", #updated) }
  table.sort(updated)
  vim.list_extend(lines, updated)
  if #failed > 0 or not finished then
    lines[#lines + 1] = "Mason tools that failed to update (see :Mason):"
    vim.list_extend(lines, failed)
  end
  return { ok = #failed == 0 and finished, lines = lines }
end

function M.steps.treesitter()
  local settings = package.loaded["codeart.settings"]
  if settings and settings.disable_plugins and settings.disable_plugins.treesitter then
    return { ok = true, lines = { "Treesitter: disabled, skipped" } }
  end
  local ok, ts = pcall(require, "nvim-treesitter")
  if not ok or type(ts.update) ~= "function" then
    return { ok = true, lines = { "Treesitter: not installed, skipped" } }
  end
  local task_ok, task = pcall(ts.update, nil, { summary = false })
  if not task_ok then
    return { ok = false, lines = { "Treesitter: :TSUpdate failed: " .. tostring(task) } }
  end
  if type(task) == "table" and task.pwait then
    local done, err = task:pwait(900000)
    if not done then
      return { ok = false, lines = { "Treesitter: :TSUpdate failed: " .. tostring(err) } }
    end
  end
  return { ok = true, lines = { "Treesitter parsers: updated (:TSUpdate)" } }
end

M.step_order = {
  { "plugins", "syncing plugins with lazy-lock.json" },
  { "mason", "updating Mason tools" },
  { "treesitter", "updating treesitter parsers" },
}

------------------------------------------------------------------------------
-- Rollback snapshots
------------------------------------------------------------------------------

---lazy-lock.json in the working tree (what is installed), or nil.
read_lock = function(root)
  local fd = io.open(vim.fs.joinpath(root, "lazy-lock.json"), "rb")
  if not fd then
    return nil
  end
  local s = fd:read("*a")
  fd:close()
  return s
end

---Snapshots, newest first. Each: { file, commit, version?, time, lock? }.
---@param dir? string
function M.snapshots(dir)
  dir = dir or M.snapshot_dir
  local list = {}
  for name, kind in vim.fs.dir(dir) do
    if kind == "file" and name:match("%.json$") then
      local path = vim.fs.joinpath(dir, name)
      local ok, data = pcall(function()
        return vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
      end)
      if ok and type(data) == "table" and type(data.commit) == "string" and type(data.time) == "number" then
        data.file = path
        list[#list + 1] = data
      end
    end
  end
  -- Newest first; `usec` orders snapshots saved within the same second.
  table.sort(list, function(a, b)
    local ta = a.time * 1e6 + (tonumber(a.usec) or 0)
    local tb = b.time * 1e6 + (tonumber(b.usec) or 0)
    if ta ~= tb then
      return ta > tb
    end
    return a.file > b.file
  end)
  return list
end

---Save a snapshot and keep only the newest M.max_snapshots.
---@param snap { dir?: string, commit: string, version?: string, lock?: string, time?: integer }
---@return boolean ok, string? err
function M.save_snapshot(snap)
  local dir = snap.dir or M.snapshot_dir
  vim.fn.mkdir(dir, "p")
  local sec, usec = vim.uv.gettimeofday()
  local time = snap.time or sec
  usec = snap.time and 0 or usec
  local data = { commit = snap.commit, version = snap.version, time = time, usec = usec, lock = snap.lock }
  local path =
    vim.fs.joinpath(dir, string.format("%s-%06d-%s.json", os.date("%Y%m%d-%H%M%S", time), usec, snap.commit:sub(1, 12)))
  local ok, err = pcall(vim.fn.writefile, { vim.json.encode(data) }, path)
  if not ok then
    return false, tostring(err)
  end
  for i, old in ipairs(M.snapshots(dir)) do
    if i > M.max_snapshots then
      os.remove(old.file)
    end
  end
  return true
end

---One line about a snapshot, for the picker and health.
function M.describe_snapshot(snap)
  return string.format(
    "%s (%s), saved %s",
    snap.version and ("CodeArt " .. snap.version) or "CodeArt",
    snap.commit:sub(1, 7),
    os.date("%Y-%m-%d %H:%M", snap.time)
  )
end

---@class CodeArtRollbackOpts
---@field root? string
---@field snapshot_dir? string
---@field index? integer restore this snapshot (1 = newest) without asking which
---@field confirm? boolean|fun(prompt: string, cb: fun(yes: boolean)) true skips the question (tests)
---@field sync? boolean run the plugin, Mason and treesitter steps (default true)
---@field steps? table<string, fun(): { ok: boolean, lines: string[] }>
---@field notify? fun(msg: string, level?: integer)
---@field on_done? fun(result: table)

---Refuse a rollback when it could lose work. Returns an error message or nil.
local function rollback_blocker(root, snap)
  if vim.fn.executable("git") ~= 1 then
    return "git was not found on PATH."
  end
  if out(git(root, { "rev-parse", "--is-inside-work-tree" })) ~= "true" then
    return short(root) .. " is not a git clone."
  end
  local git_dir = out(git(root, { "rev-parse", "--absolute-git-dir" }))
  for _, f in ipairs({ "MERGE_HEAD", "rebase-merge", "rebase-apply", "CHERRY_PICK_HEAD" }) do
    if vim.uv.fs_stat(vim.fs.joinpath(git_dir, f)) then
      return "a git merge, rebase or cherry-pick is in progress in " .. short(root) .. ". Finish or abort it first."
    end
  end
  if git(root, { "symbolic-ref", "-q", "HEAD" }).code ~= 0 then
    return "HEAD is detached. Check out your branch first (git -C " .. short(root) .. " switch main)."
  end
  local changed = M.changed_files(root)
  if #changed > 0 then
    return "you have local changes to tracked files ("
      .. table.concat(changed, ", ")
      .. "). A rollback resets the config, so it would lose them. Commit them, or drop them with git -C "
      .. short(root)
      .. " checkout -- <file>, then try again."
  end
  if git(root, { "cat-file", "-e", snap.commit .. "^{commit}" }).code ~= 0 then
    return "commit " .. snap.commit:sub(1, 12) .. " from the snapshot is not in this clone any more."
  end
  -- Never drop local commits: HEAD must not be ahead of the upstream branch.
  if git(root, { "rev-parse", "--verify", "-q", "@{u}" }).code == 0 then
    local ahead = tonumber(out(git(root, { "rev-list", "--count", "@{u}..HEAD" }))) or 0
    if ahead > 0 then
      return string.format(
        "your branch has %d local commit%s that a rollback would drop. Push or move them to another branch first.",
        ahead,
        ahead == 1 and "" or "s"
      )
    end
  end
  return nil
end

---Reset the config to `snap`. Returns the result table.
---After going back to a version from before 2.8 (no /user/ in its
---.gitignore), copy user/settings.lua and user/languages/*.lua to where that
---version reads them (codeart_settings.lua, languages/). Nothing is
---overwritten and user/ stays as it is; the next start of 2.8 or newer moves
---them back (the newer copy wins). Returns the lines to show.
function M.restore_old_layout(root)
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
    local fd = io.open(path, "wb")
    if not fd then
      return false
    end
    fd:write(content)
    fd:close()
    return true
  end
  local ignore = read(vim.fs.joinpath(root, ".gitignore")) or ""
  for line in ignore:gmatch("[^\r\n]+") do
    if vim.trim(line) == "/user/" then
      return {}
    end
  end
  local user = vim.fs.joinpath(root, "user")
  if not vim.uv.fs_stat(user) then
    return {}
  end
  local lines = {}
  local settings = vim.fs.joinpath(user, "settings.lua")
  local old = vim.fs.joinpath(root, "codeart_settings.lua")
  local content = read(settings)
  if content and not vim.uv.fs_lstat(old) and write(old, content) then
    lines[#lines + 1] = "Copied user/settings.lua to codeart_settings.lua, where this version reads it."
  end
  local langs = vim.fs.joinpath(user, "languages")
  if vim.uv.fs_stat(langs) then
    local old_langs = vim.fs.joinpath(root, "languages")
    local copied = 0
    for name, kind in vim.fs.dir(langs) do
      local dst = vim.fs.joinpath(old_langs, name)
      if kind == "file" and name:match("%.lua$") and not vim.uv.fs_lstat(dst) then
        vim.fn.mkdir(old_langs, "p")
        if write(dst, read(vim.fs.joinpath(langs, name)) or "") then
          copied = copied + 1
        end
      end
    end
    if copied > 0 then
      lines[#lines + 1] = string.format("Copied %d language pack(s) from user/languages/ to languages/.", copied)
    end
  end
  local extra = {}
  for _, rel in ipairs({ "plugins", "keymaps.lua", "autocmds.lua" }) do
    if vim.uv.fs_stat(vim.fs.joinpath(user, rel)) then
      extra[#extra + 1] = "user/" .. rel
    end
  end
  if #extra > 0 then
    lines[#lines + 1] = "This version does not read " .. table.concat(extra, ", ") .. "."
  end
  return lines
end

function M._restore(root, snap, opts)
  local say = opts.notify or notify
  local reason = rollback_blocker(root, snap)
  if reason then
    say("Rollback refused: " .. reason, vim.log.levels.ERROR)
    return { status = "refused", reason = reason }
  end
  local from = out(git(root, { "rev-parse", "HEAD" }))
  local from_version = M.version_at(root, from)
  local reset = git(root, { "reset", "--hard", "--quiet", snap.commit })
  if reset.code ~= 0 then
    say("Rollback failed: git reset failed.\n\n" .. vim.trim(reset.stderr), vim.log.levels.ERROR)
    return { status = "error", reason = "git reset failed" }
  end
  -- The plugin versions that were installed before that update.
  if snap.lock and snap.lock ~= read_lock(root) then
    local fd = io.open(vim.fs.joinpath(root, "lazy-lock.json"), "wb")
    if fd then
      fd:write(snap.lock)
      fd:close()
    end
  end
  local lines = {
    string.format(
      "CodeArt rolled back: %s -> %s",
      from_version and string.format("%s (%s)", from_version, from:sub(1, 7)) or from:sub(1, 7),
      describe(root, snap.commit)
    ),
  }
  vim.list_extend(lines, M.restore_old_layout(root))
  local level = vim.log.levels.INFO
  local result = { status = "rolled_back", old_head = from, new_head = snap.commit, steps_run = {} }
  if opts.sync ~= false then
    local steps = vim.tbl_extend("force", M.steps, opts.steps or {})
    for _, step in ipairs(M.step_order) do
      local name, label = step[1], step[2]
      progress(label)
      local ok, res = pcall(steps[name])
      result.steps_run[#result.steps_run + 1] = name
      if not ok or type(res) ~= "table" then
        res = { ok = false, lines = { name .. ": failed: " .. tostring(res) } }
      end
      if not res.ok then
        level = math.max(level, vim.log.levels.WARN)
      end
      vim.list_extend(lines, res.lines or {})
    end
  end
  lines[#lines + 1] = "Restart Neovim to load it. :CodeArtUpdate brings you back to the latest version."
  result.summary = table.concat(lines, "\n")
  say(result.summary, level)
  return result
end

---:CodeArtUpdate rollback: pick a snapshot (newest first), confirm, restore.
---@param opts? CodeArtRollbackOpts
function M.rollback(opts)
  opts = opts or {}
  local root = opts.root or vim.fn.stdpath("config")
  local say = opts.notify or notify
  local done = opts.on_done or function() end
  local snaps = M.snapshots(opts.snapshot_dir)
  if #snaps == 0 then
    say(
      "Nothing to roll back to yet. CodeArt saves a snapshot each time :CodeArtUpdate updates the config.",
      vim.log.levels.WARN
    )
    return done({ status = "no_snapshot" })
  end
  -- Check before asking, so the questions are not wasted.
  local reason = rollback_blocker(root, snaps[1])
  if reason then
    say("Rollback refused: " .. reason, vim.log.levels.ERROR)
    return done({ status = "refused", reason = reason })
  end

  local function confirm(snap)
    local prompt = "Reset "
      .. short(root)
      .. " to "
      .. M.describe_snapshot(snap)
      .. "? Your settings and other git-ignored files are not touched."
    local function go(yes)
      if yes then
        return done(M._restore(root, snap, opts))
      end
      say("Rollback cancelled. Nothing was changed.")
      done({ status = "cancelled" })
    end
    if opts.confirm == true then
      return go(true)
    elseif type(opts.confirm) == "function" then
      return opts.confirm(prompt, go)
    end
    vim.ui.select({ "Yes, roll back", "No" }, { prompt = prompt }, function(_, idx)
      go(idx == 1)
    end)
  end

  if opts.index then
    local snap = snaps[opts.index]
    if not snap then
      say("No snapshot number " .. opts.index .. ".", vim.log.levels.ERROR)
      return done({ status = "error", reason = "no such snapshot" })
    end
    return confirm(snap)
  end
  vim.ui.select(snaps, {
    prompt = "Roll CodeArt back to (newest first):",
    format_item = M.describe_snapshot,
  }, function(snap)
    if snap then
      confirm(snap)
    else
      say("Rollback cancelled. Nothing was changed.")
      done({ status = "cancelled" })
    end
  end)
end

------------------------------------------------------------------------------
-- :CodeArtUpdate
------------------------------------------------------------------------------

---@class CodeArtUpdateResult
---@field status string "updated" | "up_to_date" | "conflict" | "dirty" | "available" | "error"
---@field reason? string
---@field patch? string backup patch path
---@field stash? string stash commit sha (kept only when changes were not restored)
---@field restored? boolean local changes put back after the update
---@field old_head? string
---@field new_head? string
---@field old_version? string
---@field new_version? string
---@field commits? string[] commits pulled in (or available, for check)
---@field breaking? string[] BREAKING lines from the CHANGELOG
---@field changed_files? string[] local changes that stopped the update
---@field steps_run? string[] steps that ran, in order
---@field summary? string the final message

---@class CodeArtUpdateOpts
---@field root? string config folder (default stdpath("config"))
---@field check? boolean only report what an update would bring
---@field stash? boolean back up local changes, update, put them back
---@field sync? boolean run the plugin, Mason and treesitter steps (default true)
---@field steps? table<string, fun(): { ok: boolean, lines: string[] }> replace steps (tests)
---@field backup_dir? string
---@field snapshot_dir? string where rollback snapshots go (default M.snapshot_dir)
---@field notify? fun(msg: string, level?: integer)

---@param opts? CodeArtUpdateOpts
---@return CodeArtUpdateResult
function M.run(opts)
  opts = opts or {}
  local root = opts.root or vim.fn.stdpath("config")
  local say = opts.notify or notify
  local backup_dir = opts.backup_dir or M.backup_dir
  local E, W = vim.log.levels.ERROR, vim.log.levels.WARN

  local function fail(reason, details)
    say("Update failed: " .. reason .. (details and details ~= "" and ("\n\n" .. vim.trim(details)) or ""), E)
    return { status = "error", reason = reason }
  end

  if vim.fn.executable("git") ~= 1 then
    return fail("git was not found on PATH.")
  end
  if out(git(root, { "rev-parse", "--is-inside-work-tree" })) ~= "true" then
    return fail(
      short(root) .. " is not a git clone, so it cannot be updated with git. Reinstall CodeArt with git clone."
    )
  end

  local git_dir = out(git(root, { "rev-parse", "--absolute-git-dir" }))
  for _, f in ipairs({ "MERGE_HEAD", "rebase-merge", "rebase-apply", "CHERRY_PICK_HEAD" }) do
    if vim.uv.fs_stat(vim.fs.joinpath(git_dir, f)) then
      return fail(
        "a git merge, rebase or cherry-pick is in progress in " .. short(root) .. ". Finish or abort it first."
      )
    end
  end

  local upstream = git(root, { "rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{u}" })
  if upstream.code ~= 0 then
    return fail(
      "the current branch has no upstream branch to update from.",
      "Check out the main branch (git -C " .. short(root) .. " switch main) and try again."
    )
  end

  -- 1. Fetch first: offline or auth problems stop here, before anything changes.
  progress("fetching " .. out(upstream))
  local fetch = git(root, { "fetch", "--quiet" }, 120000)
  if fetch.code ~= 0 then
    return fail(explain(fetch.stderr), fetch.stderr)
  end

  local old_head = out(git(root, { "rev-parse", "HEAD" }))
  local new_rev = out(git(root, { "rev-parse", "@{u}" }))
  local counts = vim.split(out(git(root, { "rev-list", "--left-right", "--count", "HEAD...@{u}" })), "%s+")
  local ahead, behind = tonumber(counts[1]) or 0, tonumber(counts[2]) or 0
  local changed = M.changed_files(root)
  local old_version = M.version_at(root, old_head)

  local result = {
    old_head = old_head,
    new_head = old_head,
    old_version = old_version,
    new_version = old_version,
    commits = {},
    breaking = {},
  }

  local function list(lines, items, max)
    for i, item in ipairs(items) do
      if max and i > max then
        lines[#lines + 1] = string.format("  ... and %d more", #items - max)
        break
      end
      lines[#lines + 1] = "  " .. item
    end
  end

  if behind > 0 then
    result.commits = commits(root, "HEAD..@{u}")
    result.new_version = M.version_at(root, new_rev)
    result.breaking = M.breaking_lines(file_at(root, new_rev, "CHANGELOG.md"), old_version)
  end

  -- :CodeArtUpdate check: report and stop.
  if opts.check then
    local lines = { "CodeArt " .. describe(root, old_head) }
    if behind == 0 then
      result.status = "up_to_date"
      lines[1] = lines[1] .. " is up to date."
    else
      result.status = "available"
      lines[#lines + 1] = string.format(
        "Update available: %s, %d new commit%s:",
        describe(root, new_rev),
        behind,
        behind == 1 and "" or "s"
      )
      list(lines, result.commits, M.max_commits)
      if #result.breaking > 0 then
        lines[#lines + 1] = "BREAKING changes (see CHANGELOG.md):"
        list(lines, result.breaking)
      end
    end
    if ahead > 0 then
      lines[#lines + 1] = string.format(
        "Your config has %d local commit%s, so :CodeArtUpdate cannot fast-forward (run git pull --rebase).",
        ahead,
        ahead == 1 and "" or "s"
      )
    end
    if behind > 0 and #changed > 0 then
      lines[#lines + 1] = "Local changes that would stop :CodeArtUpdate: " .. table.concat(changed, ", ")
    end
    lines[#lines + 1] = "Nothing was changed. Run :CodeArtUpdate to update."
    result.summary = table.concat(lines, "\n")
    say(result.summary)
    return result
  end

  local git_lines = {}
  local level = vim.log.levels.INFO

  if behind == 0 then
    result.status = "up_to_date"
    git_lines[#git_lines + 1] = "CodeArt config is already up to date: " .. describe(root, old_head) .. "."
  elseif ahead > 0 then
    return fail(explain("diverged"), "Rebase them onto the update yourself: git -C " .. short(root) .. " pull --rebase")
  elseif #changed > 0 and not opts.stash then
    -- 2. Local changes stop the update: never overwrite them.
    local lines = {
      "CodeArt was not updated: you changed files that the update may replace:",
    }
    list(lines, changed)
    lines[#lines + 1] = "Nothing was changed. Choose one, then run :CodeArtUpdate again:"
    lines[#lines + 1] = "  - put your customizations in user/settings.lua (updates never touch it) and drop the edits: git -C "
      .. short(root)
      .. " checkout -- <file>"
    if vim.tbl_contains(changed, "lazy-lock.json") then
      lines[#lines + 1] =
        "    (lazy-lock.json changes come from :Lazy update; :CodeArtUpdate installs the pinned versions again)"
    end
    lines[#lines + 1] = "  - or run :CodeArtUpdate stash to save them (git stash + a patch in "
      .. short(backup_dir)
      .. "), update, and put them back"
    lines[#lines + 1] = "  - or commit them and run git -C " .. short(root) .. " pull --rebase yourself"
    result.status = "dirty"
    result.changed_files = changed
    result.reason = "local changes"
    result.summary = table.concat(lines, "\n")
    say(result.summary, W)
    return result
  else
    progress("fast-forwarding to " .. describe(root, new_rev))
    local lock_before = read_lock(root)
    local r = M._fast_forward(root, old_head, backup_dir, #changed > 0, say, fail)
    if r.status == "error" then
      return r
    end
    local snap_ok, snap_err = M.save_snapshot({
      dir = opts.snapshot_dir,
      commit = old_head,
      version = old_version,
      lock = lock_before,
    })
    if not snap_ok then
      git_lines[#git_lines + 1] = "Could not save a rollback snapshot: " .. tostring(snap_err)
    end
    result.status, result.patch, result.stash, result.restored = r.status, r.patch, r.stash, r.restored
    result.new_head = out(git(root, { "rev-parse", "HEAD" }))
    vim.list_extend(git_lines, r.lines)
    if r.status == "conflict" then
      level = W
    end
    git_lines[#git_lines + 1] = string.format(
      "Version: %s -> %s",
      old_version and string.format("%s (%s)", old_version, old_head:sub(1, 7)) or old_head:sub(1, 7),
      describe(root, result.new_head)
    )
    git_lines[#git_lines + 1] = string.format("Commits pulled in (%d):", #result.commits)
    list(git_lines, result.commits, M.max_commits)
    if #result.breaking > 0 then
      git_lines[#git_lines + 1] = "BREAKING changes (see CHANGELOG.md):"
      list(git_lines, result.breaking)
    end
  end

  -- 3. Plugins, Mason tools, treesitter parsers, in that order.
  result.steps_run = {}
  if opts.sync ~= false then
    local steps = vim.tbl_extend("force", M.steps, opts.steps or {})
    for _, step in ipairs(M.step_order) do
      local name, label = step[1], step[2]
      progress(label)
      local ok, res = pcall(steps[name])
      result.steps_run[#result.steps_run + 1] = name
      if not ok or type(res) ~= "table" then
        res = { ok = false, lines = { name .. ": failed: " .. tostring(res) } }
      end
      if not res.ok then
        level = math.max(level, W)
      end
      if name == "plugins" then
        result.plugins_changed = res.changed
      end
      vim.list_extend(git_lines, res.lines or {})
    end
    if result.status == "updated" or result.status == "conflict" then
      git_lines[#git_lines + 1] =
        "Restart Neovim to load the new version (new plugins install on start; then :checkhealth codeart)."
    end
  end
  git_lines[#git_lines + 1] = "CodeArtUpdate does not upgrade Neovim itself; use your OS package manager for that."

  result.summary = table.concat(git_lines, "\n")
  say(result.summary, level)
  return result
end

---Fast-forward to @{u}. With `dirty`, back up the local changes first (patch
---+ stash) and put them back afterwards.
---@return { status: string, lines: string[], patch?: string, stash?: string, restored?: boolean, reason?: string }
function M._fast_forward(root, old_head, backup_dir, dirty, say, fail)
  local patch, stash
  if dirty then
    local stamp = os.date("%Y%m%d-%H%M%S")
    local diff = git(root, { "diff", "HEAD", "--binary" })
    if diff.code ~= 0 then
      return fail("could not save your local changes (git diff failed). Nothing was changed.", diff.stderr)
    end
    vim.fn.mkdir(backup_dir, "p")
    patch = vim.fs.joinpath(backup_dir, stamp .. ".patch")
    local header = string.format(
      "CodeArtUpdate backup of local changes in %s, made %s on top of %s.\n"
        .. "Restore with: git -C %s apply --3way %s\n\n",
      root,
      os.date("%Y-%m-%d %H:%M:%S"),
      old_head,
      root,
      patch
    )
    local fd = io.open(patch, "wb")
    if not fd then
      return fail("could not write the backup " .. patch .. ". Nothing was changed.")
    end
    fd:write(header .. diff.stdout)
    fd:close()

    -- git stash records a commit, which needs a name and email. Use a
    -- placeholder when the user never configured git.
    local ident = {}
    if out(git(root, { "config", "user.email" })) == "" then
      ident = {
        GIT_AUTHOR_NAME = "CodeArt",
        GIT_AUTHOR_EMAIL = "codeart@localhost",
        GIT_COMMITTER_NAME = "CodeArt",
        GIT_COMMITTER_EMAIL = "codeart@localhost",
      }
    end
    local push = git(root, { "stash", "push", "-m", "CodeArtUpdate backup " .. stamp }, nil, ident)
    if push.code ~= 0 then
      return fail(
        "could not stash your local changes. Nothing was changed; a copy is in " .. short(patch) .. ".",
        push.stderr
      )
    end
    stash = out(git(root, { "rev-parse", "stash@{0}" }))
  end

  -- Fast-forward only (no network needed after the fetch).
  local merge = git(root, { "merge", "--ff-only", "--quiet", "@{u}" })
  if merge.code ~= 0 then
    if stash then
      local back = git(root, { "stash", "pop", "--index" })
      if back.code ~= 0 then
        return fail(
          explain(merge.stderr)
            .. "\nYour local changes could not be put back automatically. They are safe in stash "
            .. stash:sub(1, 12)
            .. " and in "
            .. short(patch)
            .. ".",
          merge.stderr .. "\n" .. back.stderr
        )
      end
    end
    return fail(
      explain(merge.stderr) .. (patch and ("\nYour local changes are unchanged (copy: " .. short(patch) .. ").") or ""),
      merge.stderr
    )
  end

  -- Put local changes back.
  local result = { status = "updated", patch = patch, lines = {} }
  if stash then
    local apply = git(root, { "stash", "apply", "--index", stash })
    if apply.code ~= 0 then
      -- Retry without restoring the index (staged state) before giving up.
      git(root, { "reset", "--hard", "--quiet", "HEAD" })
      apply = git(root, { "stash", "apply", stash })
    end
    local unmerged = out(git(root, { "diff", "--name-only", "--diff-filter=U" }))
    if apply.code == 0 and unmerged == "" then
      result.restored = true
      -- The changes are back in the working tree; the patch keeps a copy.
      if out(git(root, { "rev-parse", "stash@{0}" })) == stash then
        git(root, { "stash", "drop", "--quiet", "stash@{0}" })
      end
    else
      -- The tree was clean right after the fast-forward, so this only drops
      -- the half-applied changes; they are still in the stash and the patch.
      git(root, { "reset", "--hard", "--quiet", "HEAD" })
      result.status = "conflict"
      result.stash = stash
    end
  end

  if result.status == "conflict" then
    result.lines[1] = "CodeArt config updated, but your local changes conflict with the update, so they were NOT put back.\n"
      .. "They are saved in two places:\n"
      .. "  stash:  "
      .. stash:sub(1, 12)
      .. " (CodeArtUpdate backup, see `git stash list`)\n"
      .. "  patch:  "
      .. short(patch)
      .. "\nTo restore them and resolve the conflicts:\n"
      .. "  git -C "
      .. short(root)
      .. " stash apply "
      .. stash:sub(1, 12)
      .. "\nYour settings belong in user/settings.lua (never touched by updates)."
  elseif patch then
    result.lines[1] = "CodeArt config updated. Your local changes to tracked files were put back.\n"
      .. "A backup copy is in "
      .. short(patch)
      .. "\n(restore with: git -C "
      .. short(root)
      .. " apply --3way "
      .. short(patch)
      .. ")"
  else
    result.lines[1] = "CodeArt config updated."
  end
  return result
end

---:CodeArtUpdate [check|stash|rollback]
---@param arg? string
function M.command(arg)
  arg = vim.trim(arg or "")
  if arg == "" then
    return M.run()
  elseif arg == "check" then
    return M.run({ check = true })
  elseif arg == "stash" then
    return M.run({ stash = true })
  elseif arg == "rollback" then
    return M.rollback()
  end
  notify(
    "Unknown argument: "
      .. arg
      .. ". Use :CodeArtUpdate, :CodeArtUpdate check, :CodeArtUpdate stash or :CodeArtUpdate rollback.",
    vim.log.levels.ERROR
  )
end

return M
