-- Startup time budget: median of N headless `nvim --startuptime` runs for
-- the dashboard (`nvim`) and for opening a Lua file (`nvim file.lua`), with
-- the plugins lazy.nvim loaded. Fails when a median is over its budget.
--
--   nvim -l scripts/ci/startup_budget.lua
--
-- Run it from the config folder with the plugins installed (the same XDG
-- folders as a normal start). Environment:
--   STARTUP_RUNS                 measured runs per case (default 20; 3 warm-up runs first)
--   STARTUP_BUDGET_DASHBOARD_MS  budget for `nvim`          (default 100)
--   STARTUP_BUDGET_FILE_MS       budget for `nvim file.lua` (default 350)
--   STARTUP_MAX_PLUGINS_DASHBOARD / STARTUP_MAX_PLUGINS_FILE
--                                most plugins loaded at startup (default 6 / 25)
--   STARTUP_FILE                 the file to open (default lua/codeart/options.lua)
--   GITHUB_STEP_SUMMARY          when set, the table is appended to it
--
-- The time is the "NVIM STARTED" line of --startuptime: everything up to
-- VimEnter, the same number as the README's startup table. The budgets leave
-- room for slow, noisy CI runners (about 4-5x the dashboard and 3x the file
-- median of a recent machine); the plugin counts catch a plugin that stops
-- lazy-loading even when the runner happens to be fast.

local nvim = vim.v.progpath
local runs = tonumber(vim.env.STARTUP_RUNS) or 20
local file = vim.env.STARTUP_FILE or "lua/codeart/options.lua"

local cases = {
  {
    name = "`nvim` (dashboard)",
    args = {},
    budget = tonumber(vim.env.STARTUP_BUDGET_DASHBOARD_MS) or 100,
    max_plugins = tonumber(vim.env.STARTUP_MAX_PLUGINS_DASHBOARD) or 6,
  },
  {
    name = "`nvim " .. file .. "`",
    args = { file },
    budget = tonumber(vim.env.STARTUP_BUDGET_FILE_MS) or 350,
    max_plugins = tonumber(vim.env.STARTUP_MAX_PLUGINS_FILE) or 25,
  },
}

local function out(line)
  io.stdout:write(line .. "\n")
end

local function startup_ms(args)
  local log = vim.fn.tempname()
  local cmd = { nvim, "--headless", "--startuptime", log }
  vim.list_extend(cmd, args)
  vim.list_extend(cmd, { "+qa!" })
  local res = vim.system(cmd, { text = true }):wait()
  local ms
  if vim.uv.fs_stat(log) then
    for _, line in ipairs(vim.fn.readfile(log)) do
      local t = line:match("^(%d+%.%d+)%s+%d+%.%d+:%s+%-%-%- NVIM STARTED %-%-%-")
      if t then
        ms = tonumber(t) -- the last start in the file
      end
    end
    os.remove(log)
  end
  if not ms then
    error("no NVIM STARTED line (exit " .. res.code .. "): " .. (res.stderr or ""), 0)
  end
  return ms
end

local function plugins_loaded(args)
  local cmd = { nvim, "--headless" }
  vim.list_extend(cmd, args)
  vim.list_extend(cmd, {
    "+lua local s = require('lazy').stats() io.stdout:write(('%d of %d'):format(s.loaded, s.count))",
    "+qa!",
  })
  local res = vim.system(cmd, { text = true }):wait()
  local loaded, count = (res.stdout or ""):match("(%d+) of (%d+)")
  return tonumber(loaded), tonumber(count)
end

local function median(list)
  table.sort(list)
  local n = #list
  return n % 2 == 1 and list[(n + 1) / 2] or (list[n / 2] + list[n / 2 + 1]) / 2
end

local rows, failed = {}, false
for _, case in ipairs(cases) do
  for _ = 1, 3 do
    startup_ms(case.args)
  end
  local times = {}
  for i = 1, runs do
    times[i] = startup_ms(case.args)
  end
  local med = median(vim.deepcopy(times))
  table.sort(times)
  local loaded, count = plugins_loaded(case.args)
  local slow = med > case.budget
  local heavy = not loaded or loaded > case.max_plugins
  failed = failed or slow or heavy
  local verdict = {}
  if slow then
    verdict[#verdict + 1] = "❌ over the time budget"
  end
  if heavy then
    verdict[#verdict + 1] = "❌ too many plugins loaded"
  end
  rows[#rows + 1] = string.format(
    "| %s | %.1f ms | %.1f / %.1f ms | %d ms | %s of %s (max %d) | %s |",
    case.name,
    med,
    times[1],
    times[#times],
    case.budget,
    loaded or "?",
    count or "?",
    case.max_plugins,
    #verdict > 0 and table.concat(verdict, ", ") or "✅"
  )
end

local lines = {
  "### Startup time (" .. vim.trim(vim.split(vim.fn.execute("version"), "\n", { trimempty = true })[1]) .. ")",
  "",
  string.format("Median of %d headless `--startuptime` runs (after 3 warm-up runs).", runs),
  "",
  "| Start | Median | Min / max | Budget | Plugins loaded | |",
  "| --- | --- | --- | --- | --- | --- |",
}
vim.list_extend(lines, rows)
for _, line in ipairs(lines) do
  out(line)
end
if vim.env.GITHUB_STEP_SUMMARY and vim.env.GITHUB_STEP_SUMMARY ~= "" then
  local f = io.open(vim.env.GITHUB_STEP_SUMMARY, "a")
  if f then
    f:write(table.concat(lines, "\n") .. "\n\n")
    f:close()
  end
end
if failed then
  out("")
  out("Startup is over budget. Find the plugin with :Lazy profile or nvim --startuptime startup.log;")
  out("raise STARTUP_BUDGET_*_MS in .github/workflows/ci.yml only for a deliberate change.")
  os.exit(1)
end
