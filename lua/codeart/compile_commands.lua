-- :CodeArtCompileCommands (cpp pack): write a compile_commands.json for
-- clangd in projects that do not use CMake (Make, Autotools, plain scripts),
-- by running the build under Bear (https://github.com/rizsotto/Bear) or
-- compiledb (https://github.com/nickdiego/compiledb), whichever is
-- installed (Bear first).
--
--   :CodeArtCompileCommands            asks for the build command ("make")
--   :CodeArtCompileCommands make -j8   runs that build command
--
-- It runs in the project folder (the nearest Makefile / GNUmakefile /
-- build.ninja / configure above the current file, else the working
-- directory) and restarts clangd when the file is written.

local M = {}

local ROOTS = { "GNUmakefile", "Makefile", "makefile", "build.ninja", "configure", "meson.build" }

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "CodeArt" })
end

---"bear", "compiledb" or nil: the tool that is installed (Bear first).
---@return string?
function M.tool()
  for _, t in ipairs({ "bear", "compiledb" }) do
    if vim.fn.executable(t) == 1 then
      return t
    end
  end
  return nil
end

---The project folder for the current buffer.
---@return string
function M.root()
  local name = vim.api.nvim_buf_get_name(0)
  local dir = name ~= "" and vim.fs.dirname(name) or vim.fn.getcwd()
  local found = vim.fs.find(ROOTS, { upward = true, path = dir, stop = vim.uv.os_homedir() })[1]
  return found and vim.fs.dirname(found) or vim.fn.getcwd()
end

---The command line that runs `build` under `tool`.
---@param tool string "bear" or "compiledb"
---@param build string the build command, e.g. "make -j8"
---@return string[]
function M.command(tool, build)
  local args = vim.split(vim.trim(build), "%s+", { trimempty = true })
  if tool == "bear" then
    return vim.list_extend({ "bear", "--" }, args)
  end
  -- compiledb wraps make itself (it builds and records the commands). Other
  -- build commands go through a pipe: compiledb reads their output, which
  -- must show the compiler command lines (a verbose build).
  if args[1] == "make" or args[1] == "gmake" then
    return vim.list_extend({ "compiledb" }, args)
  end
  if vim.fn.has("win32") == 1 then
    return { "cmd.exe", "/c", build .. " 2>&1 | compiledb" }
  end
  return { "sh", "-c", build .. " 2>&1 | compiledb" }
end

local function entries(file)
  local fd = io.open(file, "r")
  if not fd then
    return nil
  end
  local text = fd:read("*a")
  fd:close()
  local ok, data = pcall(vim.json.decode, text)
  return ok and type(data) == "table" and #data or nil
end

---Run the build and report what was written. `on_done(ok, count)` is for
---tests.
---@param build string
---@param opts? { root?: string, tool?: string, on_done?: fun(ok: boolean, count: integer?) }
function M.run(build, opts)
  opts = opts or {}
  local tool = opts.tool or M.tool()
  local done = opts.on_done or function() end
  if not tool then
    local hints = require("codeart.install_hints")
    notify(
      "Neither bear nor compiledb is installed. "
        .. (hints.advice("bear") or "Install Bear")
        .. ", or: pip install compiledb (pipx install compiledb)",
      vim.log.levels.WARN
    )
    return done(false)
  end
  local root = opts.root or M.root()
  local cmd = M.command(tool, build)
  local out = vim.fs.joinpath(root, "compile_commands.json")
  notify(string.format("Running `%s` in %s ...", table.concat(cmd, " "), vim.fn.fnamemodify(root, ":~")))
  local ok_start, err = pcall(vim.system, cmd, { cwd = root, text = true }, function(res)
    vim.schedule(function()
      local count = entries(out)
      if res.code ~= 0 and not count then
        local tail = vim.trim((res.stderr or "") .. "\n" .. (res.stdout or ""))
        tail = table.concat(vim.list_slice(vim.split(tail, "\n"), math.max(1, #vim.split(tail, "\n") - 9)), "\n")
        notify(string.format("`%s` failed (exit %d):\n%s", build, res.code, tail), vim.log.levels.ERROR)
        return done(false)
      end
      if not count or count == 0 then
        notify(
          string.format(
            "No compile commands recorded in %s: was everything built already? Run a clean build (for example `make -B`)%s.",
            vim.fn.fnamemodify(out, ":~"),
            tool == "compiledb" and " or one that prints the compiler commands" or ""
          ),
          vim.log.levels.WARN
        )
        return done(false, count)
      end
      notify(
        string.format(
          "Wrote %s (%d entr%s)%s",
          vim.fn.fnamemodify(out, ":~"),
          count,
          count == 1 and "y" or "ies",
          res.code ~= 0 and string.format("; the build exited with %d", res.code) or ""
        ),
        res.code ~= 0 and vim.log.levels.WARN or nil
      )
      -- clangd reads the database when it starts.
      if #vim.lsp.get_clients({ name = "clangd" }) > 0 then
        pcall(vim.cmd, "lsp restart clangd")
      end
      done(true, count)
    end)
  end)
  if not ok_start then
    notify("Could not start " .. tool .. ": " .. tostring(err), vim.log.levels.ERROR)
    done(false)
  end
end

---The user command: the arguments are the build command; without them it
---asks (default "make").
function M.command_fn(opts)
  if opts.args and opts.args ~= "" then
    return M.run(opts.args)
  end
  vim.ui.input({ prompt = "Build command for compile_commands.json: ", default = "make" }, function(input)
    if input and vim.trim(input) ~= "" then
      M.run(input)
    end
  end)
end

return M
