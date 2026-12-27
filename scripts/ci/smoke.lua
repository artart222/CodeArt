-- Startup smoke test: boot CodeArt headless, open a few files, run
-- :checkhealth codeart, and fail on any error (Lua errors, E-messages,
-- error notifications). Warnings are printed but do not fail the run
-- (e.g. a missing tree-sitter CLI on a bare runner).
--
-- Run from the config directory, before init.lua is sourced:
--   nvim --headless --cmd "luafile scripts/ci/smoke.lua"
-- Exits 0 when clean, 1 otherwise.
--
-- Deprecations (vim.deprecate) are listed with the code that called the
-- deprecated API. With CODEART_DEPRECATIONS_STRICT=1 (the nightly run) a
-- deprecation called from CodeArt's own code (lua/codeart/, init.lua) fails
-- the run; ones from plugins are only printed.

local notes = {}
vim.notify = function(msg, level)
  notes[#notes + 1] = { msg = tostring(msg), level = level or vim.log.levels.INFO }
end

local function out(line)
  io.stdout:write(line .. "\n")
end

-- "name (caller)" -> { name = ..., caller = "file:line", ours = boolean }
local deprecations = {}
local runtime = vim.fs.normalize(vim.env.VIMRUNTIME or "")
local deprecate = vim.deprecate
-- Neovim's runtime modules report short sources such as "@vim/F" or
-- "@vim/_core/editor", so match those as well as absolute runtime paths.
local function is_runtime(src)
  if src:match("^@vim/") then
    return true
  end
  local path = vim.fs.normalize(src:sub(2))
  return path:find("/runtime/lua/vim/", 1, true) ~= nil
    or (runtime ~= "" and path:sub(1, #runtime + 1) == runtime .. "/")
end
vim.deprecate = function(name, ...)
  -- The first caller outside Neovim's own runtime is the code to blame.
  local caller
  for level = 2, 30 do
    local info = debug.getinfo(level, "Sl")
    if not info then
      break
    end
    local src = info.source or ""
    if src:sub(1, 1) == "@" and not is_runtime(src) and not src:find("smoke.lua", 1, true) then
      caller = src:sub(2) .. ":" .. (info.currentline or 0)
      break
    end
  end
  caller = caller or "unknown caller"
  local key = name .. " (" .. caller .. ")"
  if not deprecations[key] then
    local ours = (caller:find("/lua/codeart/", 1, true) or caller:find("/init.lua:", 1, true)) ~= nil
      and not caller:find("/lazy/", 1, true)
    deprecations[key] = { name = name, caller = caller, ours = ours }
  end
  return deprecate(name, ...)
end

local problems = {}
local function run(what, fn)
  local ok, err = pcall(fn)
  if not ok then
    problems[#problems + 1] = what .. ": " .. tostring(err)
  end
end

vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function()
    vim.schedule(function()
      run("lazy.nvim", function()
        assert(package.loaded["lazy"], "lazy.nvim is not loaded")
        local stats = require("lazy").stats()
        out(string.format("plugins: %d loaded of %d", stats.loaded, stats.count))
      end)
      run("settings", function()
        local s = require("codeart.settings")
        out("languages: " .. table.concat(s.languages, ", "))
      end)
      local files = { "init.lua", "README.md", "lua/codeart/languages/init.lua" }
      for _, file in ipairs(files) do
        if vim.uv.fs_stat(file) then
          run("open " .. file, function()
            vim.cmd.edit(file)
            vim.wait(1000)
            out(string.format("opened %s (filetype %s)", file, vim.bo.filetype))
          end)
        end
      end
      run(":CodeArtLanguages", function()
        vim.cmd("silent CodeArtLanguages")
      end)
      run(":checkhealth codeart", function()
        vim.cmd("checkhealth codeart")
        vim.wait(500)
        local text = table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
        if text:find("Failed to run healthcheck") then
          error(text, 0)
        end
      end)
      vim.wait(500)

      -- v:errmsg also holds errors that pcall() or :silent! handled on
      -- purpose (Neovim's own ftplugins unmap with :silent!), so it is only
      -- printed; real errors show up in :messages or as notifications.
      if vim.v.errmsg ~= "" then
        out("v:errmsg (not a failure): " .. vim.v.errmsg)
      end
      for _, line in ipairs(vim.split(vim.fn.execute("messages"), "\n")) do
        if line:find("E%d+:") or line:find("^Error") or line:find("stack traceback") then
          problems[#problems + 1] = "message: " .. line
        end
      end
      for _, n in ipairs(notes) do
        if n.level >= vim.log.levels.ERROR then
          problems[#problems + 1] = "error notification: " .. n.msg
        elseif n.level == vim.log.levels.WARN then
          out("warning (not a failure): " .. n.msg)
        end
      end

      local strict = vim.env.CODEART_DEPRECATIONS_STRICT == "1"
      for _, d in vim.spairs(deprecations) do
        if d.ours and strict then
          problems[#problems + 1] = "deprecated API from CodeArt: " .. d.name .. " (" .. d.caller .. ")"
        else
          out(string.format("deprecated%s: %s (%s)", d.ours and " (CodeArt)" or "", d.name, d.caller))
        end
      end

      if #problems > 0 then
        out("SMOKE FAILED")
        for _, p in ipairs(problems) do
          out("- " .. p)
        end
        vim.cmd("cquit 1")
      else
        out("SMOKE OK")
        vim.cmd("qa!")
      end
    end)
  end,
})
