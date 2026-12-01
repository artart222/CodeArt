-- :CodeArtUpdate: update the CodeArt config with git, then sync plugins.
--
-- Local changes to tracked files no longer block the update. They are saved
-- first (a patch in stdpath("state")/codeart/backups/ and a git stash), the
-- config is fast-forwarded, and the changes are put back. If they conflict
-- with the update, the updated files are kept and the changes stay in the
-- stash and the patch, with instructions to restore them.
--
-- Network problems, local commits or a missing upstream are detected before
-- anything is touched.

local M = {}

M.backup_dir = vim.fs.joinpath(vim.fn.stdpath("state"), "codeart", "backups")

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "CodeArt" })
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

---@class CodeArtUpdateResult
---@field status string "updated" | "up_to_date" | "conflict" | "error"
---@field reason? string
---@field patch? string backup patch path
---@field stash? string stash commit sha (kept only when changes were not restored)
---@field restored? boolean local changes put back after the update
---@field old_head? string
---@field new_head? string

---@param opts? { root?: string, sync?: boolean, backup_dir?: string, notify?: fun(msg: string, level?: integer) }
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
  local fetch = git(root, { "fetch", "--quiet" }, 120000)
  if fetch.code ~= 0 then
    return fail(explain(fetch.stderr), fetch.stderr)
  end

  local old_head = out(git(root, { "rev-parse", "HEAD" }))
  local counts = vim.split(out(git(root, { "rev-list", "--left-right", "--count", "HEAD...@{u}" })), "%s+")
  local ahead, behind = tonumber(counts[1]) or 0, tonumber(counts[2]) or 0
  if behind == 0 then
    say("CodeArt config is already up to date.")
    if opts.sync ~= false then
      M.sync_plugins(say)
    end
    return { status = "up_to_date", old_head = old_head, new_head = old_head }
  end
  if ahead > 0 then
    return fail(explain("diverged"), "Rebase them onto the update yourself: git -C " .. short(root) .. " pull --rebase")
  end

  -- 2. Back up local changes to tracked files (untracked and ignored files,
  --    like codeart_settings.lua, are never touched by the update).
  local dirty = out(git(root, { "status", "--porcelain", "--untracked-files=no" })) ~= ""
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

  -- 3. Fast-forward (no network needed after the fetch).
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
  local new_head = out(git(root, { "rev-parse", "HEAD" }))

  -- 4. Put local changes back.
  local result = { status = "updated", patch = patch, old_head = old_head, new_head = new_head }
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
    say(
      "CodeArt config updated, but your local changes conflict with the update, so they were NOT put back.\n"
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
        .. "\nYour settings belong in codeart_settings.lua (never touched by updates).",
      W
    )
  elseif patch then
    say(
      "CodeArt config updated. Your local changes to tracked files were put back.\n"
        .. "A backup copy is in "
        .. short(patch)
        .. "\n(restore with: git -C "
        .. short(root)
        .. " apply --3way "
        .. short(patch)
        .. ")"
    )
  else
    say("CodeArt config updated.")
  end

  if opts.sync ~= false then
    M.sync_plugins(say)
  end
  return result
end

function M.sync_plugins(say)
  say = say or notify
  local ok, lazy = pcall(require, "lazy")
  if not ok then
    say("Restart Neovim and run :Lazy sync.", vim.log.levels.WARN)
    return
  end
  lazy.sync({ wait = true })
  say(
    "Plugins synced. Restart Neovim, then run :MasonUpdate and :TSUpdate if needed.\n"
      .. "Ensure tree-sitter-cli is on PATH for treesitter installs.\n"
      .. ":CodeArtUpdate only updates CodeArt and plugins; upgrade Neovim with your OS package manager when required."
  )
end

return M
