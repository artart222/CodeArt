-- Runs one test file through neotest and checks the passed/failed counts.
--
--   CODEART_TEST_FILE=path CODEART_TEST_EXPECT=passed,failed \
--     nvim --headless -c "luafile scripts/ci/neotest_check.lua"
--
-- Run it inside the fixture project (cwd) with CodeArt as the config and the
-- language pack for the file on. Exits 0 when neotest reports exactly the
-- expected counts, 1 otherwise (with the counts and the test output).

local file = assert(vim.env.CODEART_TEST_FILE, "CODEART_TEST_FILE is not set")
local want = vim.split(vim.env.CODEART_TEST_EXPECT or "1,1", ",")
local want_passed, want_failed = tonumber(want[1]), tonumber(want[2])
local timeout = tonumber(vim.env.CODEART_TEST_TIMEOUT or "") or 300000

local done = false
local function finish(ok, msg)
  if done then
    return
  end
  done = true
  io.stdout:write(msg .. "\n")
  vim.cmd((ok and "qa!") or "cq!")
end

-- Hard stop in case neotest never reports. The language-server wait and
-- the run each use up to `timeout`, so this has to cover both.
vim.defer_fn(function()
  finish(false, "FAIL timed out after " .. timeout .. " ms: " .. file)
end, timeout * 2 + 30000)

vim.schedule(function()
  -- Treesitter parsers neotest needs to find the tests.
  local parsers = vim.split(vim.env.CODEART_TEST_PARSERS or "", ",", { trimempty = true })
  if #parsers > 0 then
    require("lazy").load({ plugins = { "nvim-treesitter" } })
    local ok, err = pcall(function()
      require("nvim-treesitter").install(parsers):wait(300000)
    end)
    if not ok then
      return finish(false, "FAIL could not install parsers " .. table.concat(parsers, ", ") .. ": " .. tostring(err))
    end
  end
  -- Load neotest first so it sees the buffer open.
  if vim.env.CODEART_TEST_SETUP_CMD and vim.env.CODEART_TEST_SETUP_CMD ~= "" then
    require("neotest")
    vim.cmd.edit(vim.fn.fnameescape(file))
    -- Setup commands may ask for consent (neotest-java's JUnit download):
    -- answer yes, nobody is there to type.
    vim.ui.select = function(items, _, on_choice)
      on_choice(items[1], 1)
    end
    local ok, err = pcall(vim.cmd, vim.env.CODEART_TEST_SETUP_CMD)
    if not ok then
      io.stdout:write("setup command failed: " .. tostring(err) .. "\n")
    end
  end
  local neotest = require("neotest")
  local nio = require("nio")
  vim.cmd.edit(vim.fn.fnameescape(file))
  local bufnr = vim.api.nvim_get_current_buf()
  local path = vim.api.nvim_buf_get_name(bufnr)
  local last_answer = "no answer"
  nio.run(function()
    local start = vim.uv.now()
    local function elapsed()
      return vim.uv.now() - start
    end
    -- Adapters that find tests through the language server (rustaceanvim)
    -- need it ready first: wait until it answers this request with a test.
    local method = vim.env.CODEART_TEST_LSP_METHOD
    if method and method ~= "" then
      local function answered()
        local client = nio.lsp.get_clients({ bufnr = bufnr })[1]
        if not client then
          return false
        end
        local err, result = client.request[method:gsub("/", "_")]({
          textDocument = { uri = vim.uri_from_fname(path) },
        }, bufnr, { timeout = 10000 })
        last_answer = vim.inspect({ err = err, result = result })
        -- Right after start rust-analyzer answers with only "cargo check",
        -- then a "test-mod ..." module runnable, and only later the
        -- individual tests ("test tests::adds"). A bare "test" substring
        -- matches test-mod and "cargo test" too, so wait until enough
        -- individual tests are listed (one per expected pass or fail).
        if err or type(result) ~= "table" then
          return false
        end
        local n = 0
        for _, runnable in ipairs(result) do
          if tostring(runnable.label):match("^test ") then
            n = n + 1
          end
        end
        return n >= (want_passed + want_failed)
      end
      while elapsed() < timeout and not answered() do
        nio.sleep(1000)
      end
      -- The run gets its own budget after the language server is ready.
      start = vim.uv.now()
    end
    -- run.run starts neotest's client, which discovers the tests first. Its
    -- own task, so waiting here does not depend on it returning.
    nio.run(function()
      neotest.run.run(path)
    end)
    local adapter
    -- neotest looks for the tests once and keeps the answer. When that one
    -- request fails (rust-analyzer answers "content modified" while it
    -- reloads the workspace) the file stays without tests until something
    -- touches it, so ask again, as saving the file would.
    local next_rediscover = 5000
    local rediscoveries = 0
    while not adapter and elapsed() < timeout do
      for _, id in ipairs(neotest.state.adapter_ids()) do
        local tree = neotest.state.positions(id, { buffer = bufnr })
        if tree and #tree:children() > 0 then
          adapter = id
        end
      end
      if not adapter then
        if elapsed() >= next_rediscover then
          next_rediscover = elapsed() + 10000
          rediscoveries = rediscoveries + 1
          vim.schedule(function()
            pcall(vim.api.nvim_exec_autocmds, "BufWritePost", { buffer = bufnr, modeline = false })
          end)
        end
        nio.sleep(200)
      end
    end
    if not adapter then
      return vim.schedule(function()
        -- Say what the language server did: adapters that find tests through
        -- it (rustaceanvim) fail silently when it never answers.
        local info = {
          "last " .. (vim.env.CODEART_TEST_LSP_METHOD or "") .. " answer: " .. last_answer,
          "asked neotest to look for the tests again " .. rediscoveries .. " times",
        }
        -- neotest's own log has the error when finding the tests failed.
        local nlog = vim.fs.joinpath(vim.fn.stdpath("log"), "neotest.log")
        if vim.uv.fs_stat(nlog) then
          local lines = vim.fn.readfile(nlog)
          vim.list_extend(info, vim.list_slice(lines, math.max(1, #lines - 40)))
        end
        for _, c in ipairs(vim.lsp.get_clients()) do
          table.insert(info, string.format("lsp client %s (id %d, stopped %s)", c.name, c.id, tostring(c:is_stopped())))
        end
        local lsp_log = vim.lsp.log.get_filename()
        if vim.uv.fs_stat(lsp_log) then
          local lines = vim.fn.readfile(lsp_log)
          vim.list_extend(info, vim.list_slice(lines, math.max(1, #lines - 30)))
        end
        finish(false, "FAIL no adapter found tests in " .. file .. "\n" .. table.concat(info, "\n"))
      end)
    end
    local counts
    -- neotest.run.run does nothing when it finds no tests yet ("No tests
    -- found") and never tries again: when the tests turn up after that
    -- first call, nothing runs. Run again if no result appears.
    local last_run = elapsed()
    local reruns = 0
    local want_total = want_passed + want_failed
    -- How long counts have been unchanged, used to give up when a result
    -- is missing rather than wait the full timeout.
    local last_seen, last_change = nil, elapsed()
    while elapsed() < timeout do
      nio.sleep(500)
      counts = neotest.state.status_counts(adapter, { buffer = bufnr })
      local running = counts and counts.running or 0
      local done = counts and (counts.passed + counts.failed + counts.skipped) or 0
      local seen = string.format(
        "%d %d %d %d",
        running,
        counts and counts.passed or 0,
        counts and counts.failed or 0,
        counts and counts.skipped or 0
      )
      if seen ~= last_seen then
        last_seen, last_change = seen, elapsed()
      end
      if running == 0 and done == 0 and elapsed() - last_run >= 5000 then
        last_run = elapsed()
        reruns = reruns + 1
        nio.run(function()
          neotest.run.run(path)
        end)
      end
      -- neotest-vstest (and others that set spec.stream) reports each test
      -- as it finishes. After the first result, status_counts can show
      -- running == 0 while later results are still in flight: the first
      -- test is no longer running, and the next one may not be marked
      -- running yet. Stopping at "any result and nothing running" is what
      -- made the csharp fixture flake as "passed 1, failed 0" when Adds
      -- had finished and FailsOnPurpose had not been counted yet. Wait
      -- until the expected totals arrive.
      if running == 0 and done >= want_total then
        break
      end
      -- If the tree only ever had one test, more results will not come.
      if running == 0 and done > 0 and done < want_total and elapsed() - last_change >= 8000 then
        break
      end
    end
    vim.schedule(function()
      local got = counts
          and string.format("passed %d, failed %d, skipped %d", counts.passed, counts.failed, counts.skipped)
        or "no results"
      local ok = counts and counts.passed == want_passed and counts.failed == want_failed
      if not ok then
        -- The end of neotest's log says why (adapter errors, the command).
        local log = vim.fs.joinpath(vim.fn.stdpath("log"), "neotest.log")
        if vim.uv.fs_stat(log) then
          local lines = vim.fn.readfile(log)
          io.stdout:write(table.concat(vim.list_slice(lines, math.max(1, #lines - 40)), "\n") .. "\n")
        end
      end
      finish(
        ok,
        string.format(
          "%s %s (%s): %s, expected passed %d, failed %d",
          ok and "ok  " or "FAIL",
          file,
          adapter,
          got,
          want_passed,
          want_failed
        )
      )
    end)
  end)
end)
