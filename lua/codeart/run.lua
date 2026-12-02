-- Running and building the project with overseer.nvim: the <leader>R keys,
-- :CodeArtRun and :CodeArtBuild.
--
-- overseer finds the tasks (Makefile targets, package.json scripts, Cargo,
-- Just, mise, .vscode/tasks.json, ...; the language packs add CMake,
-- dotnet, Maven, Gradle, Go, Python and single-file templates, see
-- lua/codeart/run_templates.lua). The first :CodeArtRun lists them; after
-- that :CodeArtRun reruns the last task and :CodeArtRun pick lists them again.
-- Tests stay on :CodeArtTest (neotest). Nothing here loads overseer until a
-- key or a command is used.

local M = {}

-- :CodeArtRun <action>, in the order shown by completion.
M.order = { "last", "pick", "build", "list", "quickfix", "stop" }

-- The last task CodeArt started: its name and the folder it was found in, so
-- it can be found again after overseer disposed of the finished task.
M.last = nil

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "CodeArt" })
end

function M.enabled()
  return not require("codeart.settings").disable_plugins.overseer
end

local function overseer()
  return require("overseer")
end

---Where to look for tasks: the folder of the current file, else the cwd
---(what overseer itself uses).
function M.search_dir()
  local dir = vim.fn.getcwd()
  if vim.bo.buftype == "" then
    local name = vim.api.nvim_buf_get_name(0)
    if name ~= "" then
      dir = vim.fn.fnamemodify(name, ":p:h")
    end
  end
  return dir
end

---The current file (empty for special buffers), what the pack templates
---run ($FILE).
local function current_file()
  if vim.bo.buftype ~= "" then
    return ""
  end
  return vim.api.nvim_buf_get_name(0)
end

---overseer search parameters for `dir`; `file` and `filetype` default to
---the current buffer's (codeart_file is read by lua/codeart/run_templates.lua).
local function search_params(dir, file, filetype)
  return { dir = dir, filetype = filetype or vim.bo.filetype, codeart_file = file or current_file() }
end

local function remember(task, params)
  if task then
    M.last = { name = task.name, dir = params.dir, params = params, task = task }
  end
end

local function no_tasks(dir)
  notify(
    "No tasks to run in "
      .. vim.fn.fnamemodify(dir, ":~")
      .. ".\nCodeArt finds Makefile, CMake, package.json, Cargo, go.mod, Python, Maven, Gradle, dotnet, Docker, Justfile, mise and .vscode/tasks.json tasks, and runs single files.",
    vim.log.levels.WARN
  )
end

---Every task template overseer finds for `dir` (not hidden ones), and the
---search parameters used (pass them to M.start).
---@param dir string
---@param cb fun(templates: table[], params: table)
function M.templates(dir, cb)
  local params = search_params(dir)
  require("overseer.template").list(vim.deepcopy(params), function(templates)
    cb(
      vim.tbl_filter(function(t)
        return not t.hide
      end, templates or {}),
      params
    )
  end)
end

---Start the template `tmpl` found in `dir` (or with the search `params` of
---an earlier run).
function M.start(tmpl, dir, on_started, params)
  params = params or search_params(dir)
  overseer().run_task({ name = tmpl.name, search_params = vim.deepcopy(params) }, function(task, err)
    if not task then
      notify("Could not start " .. tmpl.name .. ": " .. tostring(err), vim.log.levels.ERROR)
      return
    end
    remember(task, params)
    -- Show the output in overseer's task list (a split; the cursor stays).
    if #vim.api.nvim_list_uis() > 0 then
      overseer().open({ enter = false })
    end
    if on_started then
      on_started(task)
    end
  end)
end

local function format_item(t)
  return t.desc and string.format("%s (%s)", t.name, t.desc) or t.name
end

---Ask which of `templates` to run (no prompt when there is only one).
local function choose(templates, dir, prompt, on_started, params)
  if #templates == 1 then
    return M.start(templates[1], dir, on_started, params)
  end
  vim.ui.select(templates, { prompt = prompt, format_item = format_item, kind = "overseer_template" }, function(t)
    if t then
      M.start(t, dir, on_started, params)
    end
  end)
end

---List every task in the current folder and run the one you pick.
function M.pick(on_started)
  local dir = M.search_dir()
  M.templates(dir, function(templates, params)
    if #templates == 0 then
      return no_tasks(dir)
    end
    choose(templates, dir, "Run a task:", on_started, params)
  end)
end

local BUILD_NAMES = {
  "^make$",
  "^make all$",
  "^make build$",
  "build",
}

---The build-like templates in `templates`: tagged BUILD by overseer (cargo
---build, go build, VS Code build tasks), else names like `make all` or
---`npm run build`.
function M.build_candidates(templates)
  local tagged = vim.tbl_filter(function(t)
    return vim.tbl_contains(t.tags or {}, "BUILD")
  end, templates)
  if #tagged > 0 then
    return tagged
  end
  for _, pattern in ipairs(BUILD_NAMES) do
    local named = vim.tbl_filter(function(t)
      return t.name:find(pattern) ~= nil
    end, templates)
    if #named > 0 then
      return named
    end
  end
  return {}
end

---Run the project's build task (ask when there are several).
function M.build(on_started)
  local dir = M.search_dir()
  M.templates(dir, function(templates, params)
    if #templates == 0 then
      return no_tasks(dir)
    end
    local builds = M.build_candidates(templates)
    if #builds == 0 then
      notify("No build task found here. Pick one with :CodeArtRun pick (<leader>Rp).", vim.log.levels.WARN)
      return
    end
    choose(builds, dir, "Build with:", on_started, params)
  end)
end

local function last_task()
  local t = M.last and M.last.task
  if t and not t:is_disposed() then
    return t
  end
  return nil
end

---Rerun the last task. Returns false (and says so) when there is none.
function M.rerun(on_started)
  if not M.last then
    notify("No task has run yet. Pick one with :CodeArtRun pick (<leader>Rp).", vim.log.levels.WARN)
    return false
  end
  local task = last_task()
  if task then
    task:restart(true)
    if on_started then
      on_started(task)
    end
    return true
  end
  -- overseer disposed of the finished task: find the template again.
  M.start({ name = M.last.name }, M.last.dir, on_started, M.last.params)
  return true
end

---:CodeArtRun with no argument: rerun the last task, or pick one.
function M.run(on_started)
  if M.last then
    return M.rerun(on_started)
  end
  M.pick(on_started)
end

---Show or hide overseer's task list.
function M.list()
  overseer().toggle({ enter = false })
end

---Put the last task's output in the quickfix list (with 'errorformat').
function M.quickfix()
  local task = last_task()
  local buf = task and task:get_bufnr()
  if not buf or not vim.api.nvim_buf_is_valid(buf) then
    notify("No task output to send to the quickfix list. Run a task first.", vim.log.levels.WARN)
    return
  end
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  vim.fn.setqflist({}, " ", { title = task.name, lines = lines, efm = vim.o.errorformat })
  vim.cmd("botright copen")
end

---Stop the last task if it is still running.
function M.stop()
  local task = last_task()
  if task and task:is_running() then
    task:stop()
    notify("Stopped " .. task.name)
  else
    notify("No task is running.", vim.log.levels.WARN)
  end
end

M.actions = {
  last = function()
    M.rerun()
  end,
  pick = function()
    M.pick()
  end,
  build = function()
    M.build()
  end,
  list = M.list,
  quickfix = M.quickfix,
  stop = M.stop,
}

function M.dispatch(action)
  action = vim.trim(action or "")
  if action == "" then
    return M.run()
  end
  local fn = M.actions[action]
  if not fn then
    notify(
      string.format("Unknown :CodeArtRun action %q. Use one of: %s.", action, table.concat(M.order, ", ")),
      vim.log.levels.WARN
    )
    return
  end
  fn()
end

M.maps = {
  { "<leader>Rr", "", "Run the last task (or pick one)" },
  { "<leader>Rp", "pick", "Pick a task to run" },
  { "<leader>Rb", "build", "Build the project" },
  { "<leader>Rl", "list", "Toggle the task list" },
  { "<leader>Rq", "quickfix", "Task output to quickfix" },
  { "<leader>RS", "stop", "Stop the running task" },
}

---lazy.nvim key specs for overseer.nvim.
function M.keys()
  return vim.tbl_map(function(m)
    return {
      m[1],
      function()
        M.dispatch(m[2])
      end,
      desc = m[3],
    }
  end, M.maps)
end

---:CodeArtRun and :CodeArtBuild (from the overseer spec's init, so overseer
---itself loads only when used).
function M.create_commands()
  vim.api.nvim_create_user_command("CodeArtRun", function(opts)
    M.dispatch(opts.args)
  end, {
    nargs = "?",
    complete = function(lead)
      return vim.tbl_filter(function(a)
        return a:find(lead, 1, true) == 1
      end, M.order)
    end,
    desc = "Run a project task: " .. table.concat(M.order, ", ") .. " (no argument: rerun the last task)",
  })
  vim.api.nvim_create_user_command("CodeArtBuild", function()
    M.build()
  end, { nargs = 0, desc = "Run the project's build task" })
end

return M
