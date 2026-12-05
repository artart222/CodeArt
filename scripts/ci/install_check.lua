-- Fresh-install check, used by .github/workflows/install.yml after the
-- installer ran and lazy.nvim installed the plugins:
--   1. :CodeArtLanguages install, then wait until every tool and parser of
--      the active language packs is installed (tools skipped because a
--      runtime is missing count as done and are listed);
--   2. :checkhealth codeart, printed in full, failing on any ERROR entry;
--   3. opens a small file for each active pack (lua, python, ...) and waits
--      for the pack's language servers to attach, so a tool that installed
--      but cannot run (wrong libc, missing runtime) fails here.
--
-- Run from the config directory, before init.lua is sourced:
--   nvim --headless --cmd "luafile scripts/ci/install_check.lua"
-- CODEART_INSTALL_TIMEOUT (seconds, default 600) bounds the wait;
-- CODEART_LSP_CHECK=0 skips step 3.
-- Exits 0 when clean, 1 otherwise.

local notes = {}
vim.notify = function(msg, level)
  notes[#notes + 1] = { msg = tostring(msg), level = level or vim.log.levels.INFO }
  io.stdout:write(string.format("[notify %s] %s\n", level or vim.log.levels.INFO, tostring(msg)))
end

local function out(line)
  io.stdout:write(line .. "\n")
end

local problems = {}

local function finish()
  for _, n in ipairs(notes) do
    if n.level >= vim.log.levels.ERROR then
      problems[#problems + 1] = "error notification: " .. n.msg
    end
  end
  if #problems > 0 then
    out("INSTALL CHECK FAILED")
    for _, p in ipairs(problems) do
      out("- " .. p)
    end
    vim.cmd("cquit 1")
  else
    out("INSTALL CHECK OK")
    vim.cmd("qa!")
  end
end

local function check_health()
  local ok, err = pcall(vim.cmd, "checkhealth codeart")
  if not ok then
    problems[#problems + 1] = ":checkhealth codeart: " .. tostring(err)
    return
  end
  vim.wait(1000)
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  out("----- :checkhealth codeart -----")
  for _, line in ipairs(lines) do
    out(line)
    if line:find("ERROR", 1, true) or line:find("Failed to run healthcheck", 1, true) then
      problems[#problems + 1] = "health: " .. vim.trim(line)
    end
  end
  out("--------------------------------")
end

-- Mason creates a package's folder before the install finishes, so also
-- wait until none of the packs' packages is still installing.
local function installing()
  local ok, registry = pcall(require, "mason-registry")
  if not ok then
    return false
  end
  for _, e in ipairs(require("codeart.languages").get_tools().mason) do
    local okp, pkg = pcall(registry.get_package, e.name)
    if okp and pkg:is_installing() then
      return true
    end
  end
  return false
end

-- A file extension per pack for the language server check.
local EXT = { lua = "lua", python = "py", go = "go", rust = "rs", bash = "sh", yaml = "yaml", toml = "toml" }
-- Servers to expect on that file when not all of pack.lsp (helm_ls only
-- attaches to chart templates; scripts/ci/pack_check.lua checks it).
local SERVERS = { yaml = { "yamlls" } }

local function check_lsp()
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, "p")
  for _, pack in ipairs(require("codeart.languages").packs) do
    local ext = EXT[pack.name]
    if ext and pack.lsp and #pack.lsp > 0 then
      local file = vim.fs.joinpath(dir, "check_" .. pack.name .. "." .. ext)
      vim.fn.writefile({ "" }, file)
      vim.cmd.edit(vim.fn.fnameescape(file))
      local buf = vim.api.nvim_get_current_buf()
      local want, servers = {}, SERVERS[pack.name] or pack.lsp
      for _, name in ipairs(servers) do
        want[name] = true
      end
      local function attached()
        local got = {}
        for _, c in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
          got[c.name] = true
        end
        for name in pairs(want) do
          if not got[name] then
            return false, got
          end
        end
        return true, got
      end
      local ok = vim.wait(60000, function()
        return (attached())
      end, 500)
      local _, got = attached()
      local names = vim.tbl_keys(got)
      table.sort(names)
      if ok then
        out(string.format("lsp %s: attached %s", pack.name, table.concat(names, ", ")))
      else
        problems[#problems + 1] = string.format(
          "lsp %s: expected %s to attach, got {%s} (see :LspInfo / :checkhealth vim.lsp)",
          pack.name,
          table.concat(servers, ", "),
          table.concat(names, ", ")
        )
      end
    end
  end
end

vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function()
    vim.schedule(function()
      local install = require("codeart.languages.install")
      out("language packs: " .. table.concat(require("codeart.settings").languages, ", "))
      local timeout = (tonumber(vim.env.CODEART_INSTALL_TIMEOUT) or 600) * 1000
      local function has_error()
        for _, n in ipairs(notes) do
          if n.level >= vim.log.levels.ERROR then
            return true
          end
        end
        return false
      end
      -- Downloads fail now and then on CI runners: one retry, like a user
      -- running :CodeArtLanguages install again.
      local m
      for attempt = 1, 2 do
        local ok, err = pcall(vim.cmd, "CodeArtLanguages install")
        if not ok then
          problems[#problems + 1] = ":CodeArtLanguages install: " .. tostring(err)
          return finish()
        end
        vim.wait(timeout, function()
          m = install.missing()
          return has_error() or (#m.install == 0 and #m.parsers == 0 and not installing())
        end, 1000)
        m = install.missing()
        if #m.install == 0 and #m.parsers == 0 and not installing() then
          break
        end
        if attempt == 1 then
          out("attempt 1 left something not installed; trying :CodeArtLanguages install again")
          vim.wait(30000, function()
            return not installing()
          end, 500)
          local kept = {}
          for _, n in ipairs(notes) do
            if n.level < vim.log.levels.ERROR then
              kept[#kept + 1] = n
            end
          end
          notes = kept
        end
      end
      if #m.install > 0 or #m.parsers > 0 then
        problems[#problems + 1] = string.format(
          "not installed: tools {%s}, parsers {%s}",
          table.concat(m.install, ", "),
          table.concat(m.parsers, ", ")
        )
        local log = vim.fs.joinpath(vim.fn.stdpath("log"), "mason.log")
        if vim.uv.fs_stat(log) then
          out("----- last lines of " .. log .. " -----")
          local lines = vim.fn.readfile(log)
          for i = math.max(1, #lines - 40), #lines do
            out(lines[i])
          end
        end
      else
        out("all language pack tools and parsers are installed")
      end
      if m.skipped and #m.skipped > 0 then
        local names = {}
        for _, s in ipairs(m.skipped) do
          names[#names + 1] = type(s) == "table" and (s.name or vim.inspect(s)) or tostring(s)
        end
        out("skipped (runtime missing): " .. table.concat(names, ", "))
      end
      check_health()
      if vim.env.CODEART_LSP_CHECK ~= "0" then
        check_lsp()
      end
      finish()
    end)
  end,
})
