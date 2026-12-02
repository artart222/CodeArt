-- First-use time budget: how long the first use of a lazily loaded CodeArt
-- feature takes in a fresh Neovim, which startup_budget.lua does not see.
-- Each case runs in a new headless `nvim lua/codeart/options.lua`; the time is
-- measured inside it with vim.uv.hrtime() around the first call. Fails when a
-- median is over its budget.
--
--   nvim -l scripts/ci/first_use_budget.lua
--
-- Run it from the config folder with the plugins installed (the same XDG
-- folders as a normal start). Environment:
--   FIRST_USE_RUNS         measured runs per case (default 7; 1 warm-up run first)
--   FIRST_USE_BUDGET_<ID>  budget in ms for one case, e.g. FIRST_USE_BUDGET_RUN
--   GITHUB_STEP_SUMMARY    when set, the table is appended to it
--
-- Cases (ids): RUN (the run templates of every pack, as the first :CodeArtRun
-- builds them, through overseer), LANGUAGES (:CodeArtLanguages), PROJECTS
-- (the :CodeArtProjects list) and HEALTH (:checkhealth codeart). The budgets
-- started at 5x or more an Apple M-series median (RUN 45 ms, LANGUAGES 0.5 ms,
-- PROJECTS 1.4 ms, HEALTH 96 ms), to leave room for CI runners; lower them to
-- about 1.5x the CI median once it is known, and re-base them when a case gets
-- deliberately heavier.

local nvim = vim.v.progpath
local runs = tonumber(vim.env.FIRST_USE_RUNS) or 7
local file = "lua/codeart/options.lua"

local cases = {
  {
    id = "RUN",
    name = "first `:CodeArtRun` (templates)",
    budget = 250,
    code = [[
      local done = false
      require("codeart.run").templates(vim.fn.getcwd(), function() done = true end)
      vim.wait(10000, function() return done end, 5)
      assert(done, "templates callback never ran")
    ]],
  },
  {
    id = "LANGUAGES",
    name = "`:CodeArtLanguages`",
    budget = 50,
    code = [[vim.cmd("CodeArtLanguages")]],
  },
  {
    id = "PROJECTS",
    name = "`:CodeArtProjects` list",
    budget = 50,
    code = [[require("codeart.projects").list()]],
  },
  {
    id = "HEALTH",
    name = "`:checkhealth codeart`",
    budget = 1000,
    code = [[vim.cmd("checkhealth codeart")]],
  },
}

local function out(line)
  io.stdout:write(line .. "\n")
end

local function measure(case)
  local lua = table.concat({
    "local t0 = vim.uv.hrtime()",
    "local ok, err = pcall(function() " .. case.code .. " end)",
    "local ms = (vim.uv.hrtime() - t0) / 1e6",
    "io.stdout:write(ok and ('FIRSTUSE %.3f'):format(ms) or ('FIRSTUSE_ERROR ' .. tostring(err)))",
  }, "\n")
  local script = vim.fn.tempname() .. ".lua"
  vim.fn.writefile(vim.split(lua, "\n"), script)
  local res = vim
    .system({ nvim, "--headless", file, "-c", "luafile " .. script, "-c", "qa!" }, { text = true })
    :wait(60000)
  os.remove(script)
  local stdout = res.stdout or ""
  local err = stdout:match("FIRSTUSE_ERROR ([^\n]*)")
  if err then
    error(case.name .. ": " .. err, 0)
  end
  local ms = tonumber(stdout:match("FIRSTUSE (%d+%.%d+)"))
  if not ms then
    error(case.name .. ": no result (exit " .. tostring(res.code) .. "): " .. (res.stderr or ""), 0)
  end
  return ms
end

local function median(list)
  table.sort(list)
  local n = #list
  return n % 2 == 1 and list[(n + 1) / 2] or (list[n / 2] + list[n / 2 + 1]) / 2
end

local rows, failed = {}, false
for _, case in ipairs(cases) do
  local budget = tonumber(vim.env["FIRST_USE_BUDGET_" .. case.id]) or case.budget
  measure(case)
  local times = {}
  for i = 1, runs do
    times[i] = measure(case)
  end
  local med = median(times)
  local slow = med > budget
  failed = failed or slow
  rows[#rows + 1] = string.format(
    "| %s | %.1f ms | %.1f / %.1f ms | %d ms | %s |",
    case.name,
    med,
    times[1],
    times[#times],
    budget,
    slow and "❌ over the budget" or "✅"
  )
end

local lines = {
  "### First use (" .. vim.trim(vim.split(vim.fn.execute("version"), "\n", { trimempty = true })[1]) .. ")",
  "",
  string.format("Median of %d fresh headless starts (after 1 warm-up run), timed inside Neovim.", runs),
  "",
  "| First use | Median | Min / max | Budget | |",
  "| --- | --- | --- | --- | --- |",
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
os.exit(failed and 1 or 0)
