-- :CodeArtProjects (<leader>fp): pick a recent project, cd into it, and load
-- its session when sessions are on and it has one; otherwise find a file in
-- it. Projects are the git roots of your recent files and the folders that
-- have a saved session (config.sessions). No plugin of its own: the list
-- opens in the configured picker (config.picker).

local M = {}

-- How many recent files to look through.
M.max_oldfiles = 300

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "CodeArt" })
end

local function normalize(dir)
  return vim.fs.normalize(vim.fn.fnamemodify(dir, ":p")):gsub("(.)/$", "%1")
end

---Folders with a saved session (read from the session files, since the file
---names do not keep the path).
---@return string[]
function M.session_dirs()
  local sessions = require("codeart.sessions")
  local base = vim.fs.joinpath(vim.fn.stdpath("data"), sessions.dir)
  local out = {}
  if vim.fn.isdirectory(base) == 0 then
    return out
  end
  for name, kind in vim.fs.dir(base) do
    if kind == "file" and name:match("%.json$") then
      local fd = io.open(vim.fs.joinpath(base, name), "r")
      if fd then
        local ok, data = pcall(vim.json.decode, fd:read("*a"))
        fd:close()
        local cwd = ok and type(data) == "table" and type(data.global) == "table" and data.global.cwd
        if type(cwd) == "string" then
          out[#out + 1] = cwd
        end
      end
    end
  end
  return out
end

---Recent projects, most recent first.
---@param opts? { oldfiles?: string[], session_dirs?: string[], cwd?: string }
---@return { dir: string, name: string, session: boolean }[]
function M.list(opts)
  opts = opts or {}
  local seen, out = {}, {}
  local with_session = {}
  local sessions_on = require("codeart.sessions").enabled()
  local session_dirs = opts.session_dirs or (sessions_on and M.session_dirs() or {})
  for _, d in ipairs(session_dirs) do
    with_session[normalize(d)] = true
  end
  local function add(dir)
    if not dir then
      return
    end
    dir = normalize(dir)
    if seen[dir] or vim.fn.isdirectory(dir) == 0 then
      return
    end
    seen[dir] = true
    out[#out + 1] = { dir = dir, name = vim.fn.fnamemodify(dir, ":t"), session = with_session[dir] == true }
  end
  local oldfiles = opts.oldfiles or vim.v.oldfiles
  for i, file in ipairs(oldfiles) do
    if i > M.max_oldfiles then
      break
    end
    if not file:match("^%a[%w+.-]*://") and vim.uv.fs_stat(file) then
      add(vim.fs.root(file, ".git"))
    end
  end
  for _, d in ipairs(session_dirs) do
    add(d)
  end
  return out
end

local function label(p)
  return string.format("%-24s %s%s", p.name, vim.fn.fnamemodify(p.dir, ":~"), p.session and "  [session]" or "")
end

---cd into a project, then load its session or find a file in it.
function M.open(p)
  vim.cmd.cd(vim.fn.fnameescape(p.dir))
  local sessions = require("codeart.sessions")
  if p.session and sessions.enabled() and pcall(require, "resession") and sessions.exists() then
    sessions.actions.load()
    return
  end
  local picker = require("codeart.picker")
  if picker.available() then
    picker.open("find_files")
  else
    notify("Now in " .. vim.fn.fnamemodify(p.dir, ":~"))
  end
end

local function pick_snacks(S, items)
  S.picker.pick({
    source = "codeart_projects",
    title = "Projects",
    items = vim.tbl_map(function(p)
      return { text = p.name .. " " .. p.dir, file = p.dir, dir = true, project = p }
    end, items),
    format = function(item)
      local p = item.project
      local ret = { { p.name, "SnacksPickerFile" }, { "  " }, { vim.fn.fnamemodify(p.dir, ":~"), "SnacksPickerDir" } }
      if p.session then
        ret[#ret + 1] = { "  [session]", "SnacksPickerComment" }
      end
      return ret
    end,
    preview = "directory",
    confirm = function(picker, item)
      picker:close()
      if item then
        M.open(item.project)
      end
    end,
  })
end

local function pick_telescope(items)
  local pickers = require("telescope.pickers")
  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local actions = require("telescope.actions")
  local state = require("telescope.actions.state")
  pickers
    .new({}, {
      prompt_title = "Projects",
      finder = finders.new_table({
        results = items,
        entry_maker = function(p)
          return { value = p, display = label(p), ordinal = p.name .. " " .. p.dir }
        end,
      }),
      sorter = conf.generic_sorter({}),
      attach_mappings = function(bufnr)
        actions.select_default:replace(function()
          local entry = state.get_selected_entry()
          actions.close(bufnr)
          if entry then
            M.open(entry.value)
          end
        end)
        return true
      end,
    })
    :find()
end

---Open the project picker.
function M.pick()
  local items = M.list()
  if #items == 0 then
    notify("No recent projects yet: open a file in a git repository first.", vim.log.levels.WARN)
    return
  end
  local picker = require("codeart.picker")
  if picker.available() then
    if picker.backend() == "snacks" then
      local ok, S = pcall(require, "snacks")
      if ok then
        return pick_snacks(S, items)
      end
    elseif pcall(require, "telescope") then
      return pick_telescope(items)
    end
  end
  vim.ui.select(items, { prompt = "Projects", format_item = label }, function(p)
    if p then
      M.open(p)
    end
  end)
end

return M
