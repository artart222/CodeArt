-- Android extra (config.extras.android): Gradle tasks, the device to run on,
-- logcat and the emulator, from Neovim. Keys under <leader>A, the
-- :CodeArtAndroid command, and a "codeart-android" overseer template
-- provider, so the Gradle tasks are also in <leader>Rp.
--
--   SDK      config.android.sdk, else ANDROID_HOME, ANDROID_SDK_ROOT, sdk.dir
--            in the project's local.properties, else the usual install
--            folder. adb is <sdk>/platform-tools/adb and the emulator
--            <sdk>/emulator/emulator (else whatever is on PATH).
--   project  the folder with settings.gradle(.kts) (or gradlew) above the
--            current file, when a build file there or one folder down
--            applies an Android plugin (com.android.application, ...).
--   device   picked with <leader>Ad; the only connected device is used
--            without asking. Gradle gets it as ANDROID_SERIAL, adb as -s.
--
-- No plugin of its own: tasks run through overseer.nvim (a terminal split
-- when overseer is off), the rest is adb and emulator run with vim.system.

local M = {}

local TITLE = "CodeArt Android"

M.prefix = "<leader>A"
M.is_win = vim.fn.has("win32") == 1

-- Logcat priorities, lowest first.
M.LEVELS = { "V", "D", "I", "W", "E", "F" }

-- serial: the picked device. logcat: the running logcat (see M.logcat_start).
M.state = { serial = nil, logcat = nil }

local DEFAULTS = {
  sdk = "",
  variant = "debug",
  module = "",
  package = "",
  logcat_level = "I",
  logcat_max_lines = 10000,
  gradle_tasks = {},
  emulator_args = {},
}

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = TITLE })
end

local function warn(msg)
  notify(msg, vim.log.levels.WARN)
end

local function read(path)
  local fd = io.open(path, "rb")
  if not fd then
    return nil
  end
  local s = fd:read("*a")
  fd:close()
  return s
end

local function is_dir(path)
  local stat = path and path ~= "" and vim.uv.fs_stat(path)
  return stat and stat.type == "directory" or false
end

local function short(path)
  return vim.fn.fnamemodify(path, ":~")
end

---config.android over the defaults.
function M.opts()
  local o = require("codeart.settings").config.android
  return vim.tbl_extend("force", DEFAULTS, type(o) == "table" and o or {})
end

-- ---------------------------------------------------------------------------
-- SDK and tools
-- ---------------------------------------------------------------------------

---sdk.dir from local.properties in `root` (Android Studio writes it; on
---Windows the value is escaped: C\:\\Users\\...).
function M.local_properties_sdk(root)
  local text = root and read(vim.fs.joinpath(root, "local.properties"))
  if not text then
    return nil
  end
  for line in text:gmatch("[^\r\n]+") do
    local v = line:match("^%s*sdk%.dir%s*[=:]%s*(.-)%s*$")
    if v and v ~= "" then
      return (v:gsub("\\(.)", "%1"))
    end
  end
  return nil
end

---Where Android Studio installs the SDK on this system.
function M.default_sdk_dirs()
  if M.is_win then
    local local_app_data = vim.env.LOCALAPPDATA
    return local_app_data and { vim.fs.joinpath(local_app_data, "Android", "Sdk") } or {}
  end
  local home = vim.uv.os_homedir() or ""
  if vim.fn.has("mac") == 1 then
    return { vim.fs.joinpath(home, "Library", "Android", "sdk") }
  end
  return { vim.fs.joinpath(home, "Android", "Sdk") }
end

---The Android SDK folder and where it came from, or nil.
---@param root? string the project folder (for local.properties)
---@return string? dir, string? source
function M.sdk(root)
  local candidates = {}
  local configured = M.opts().sdk
  if type(configured) == "string" and configured ~= "" then
    candidates[#candidates + 1] = { vim.fn.expand(configured), "config.android.sdk" }
  end
  for _, var in ipairs({ "ANDROID_HOME", "ANDROID_SDK_ROOT" }) do
    local v = vim.env[var]
    if v and v ~= "" then
      candidates[#candidates + 1] = { v, var }
    end
  end
  local from_properties = M.local_properties_sdk(root)
  if from_properties then
    candidates[#candidates + 1] = { from_properties, "local.properties" }
  end
  for _, dir in ipairs(M.default_sdk_dirs()) do
    candidates[#candidates + 1] = { dir, "default location" }
  end
  for _, c in ipairs(candidates) do
    if is_dir(c[1]) then
      return c[1], c[2]
    end
  end
  return nil
end

-- Tool -> SDK folder it lives in, and the SDK package that brings it.
M.tools = {
  adb = { dir = "platform-tools", package = "platform-tools", label = "Android SDK Platform-Tools" },
  emulator = { dir = "emulator", package = "emulator", label = "Android Emulator" },
}

---Full path of adb or emulator: from the SDK, else from PATH, else nil.
---@param name "adb"|"emulator"
---@param root? string
function M.tool(name, root)
  local exe = M.is_win and (name .. ".exe") or name
  local sdk = M.sdk(root)
  if sdk then
    local path = vim.fs.joinpath(sdk, M.tools[name].dir, exe)
    if vim.fn.executable(path) == 1 then
      return path
    end
  end
  local path = vim.fn.exepath(name)
  return path ~= "" and path or nil
end

---What to do when `name` is missing.
function M.missing_hint(name, root)
  local t = M.tools[name]
  local sdk = M.sdk(root)
  if not sdk then
    return string.format(
      "%s was not found: no Android SDK. Set ANDROID_HOME (or ANDROID_SDK_ROOT) to the SDK folder, "
        .. "or config.android.sdk. Android Studio shows the folder in Settings > Languages & Frameworks > Android SDK.",
      name
    )
  end
  return string.format(
    "%s was not found in the Android SDK at %s (%s/) or on PATH. Install %s with the SDK Manager (sdkmanager %q).",
    name,
    short(sdk),
    t.dir,
    t.label,
    t.package
  )
end

---The path of `name`, or nil after a warning that says how to get it.
function M.need(name)
  local root = M.root()
  local path = M.tool(name, root)
  if not path then
    warn(M.missing_hint(name, root))
  end
  return path
end

-- ---------------------------------------------------------------------------
-- The project
-- ---------------------------------------------------------------------------

local BUILD_FILES = { "build.gradle.kts", "build.gradle" }

-- Plugin ids (and version catalog aliases such as libs.plugins.android.application).
local PLUGIN_KINDS = {
  { "android%.application", "application" },
  { "android%.library", "library" },
  { "com%.android%.test", "test" },
  { "com%.android%.dynamic%-feature", "dynamic-feature" },
}

---The kind of Android module a build file makes, or nil. Lines with
---`apply false` (a root build file that only declares the plugins) and
---comment lines do not count.
---@param text string
---@return string?
function M.module_kind(text)
  for line in text:gmatch("[^\r\n]+") do
    if not line:find("apply%s*%(?%s*false") and not line:match("^%s*//") then
      for _, k in ipairs(PLUGIN_KINDS) do
        if line:find(k[1]) then
          return k[2]
        end
      end
    end
  end
  return nil
end

---The Android modules of the project in `root` (the root itself and the
---folders right under it), sorted by name. The root module's name is "".
---@return { name: string, dir: string, kind: string, text: string }[]
function M.modules(root)
  local out = {}
  local function look(dir, name)
    for _, file in ipairs(BUILD_FILES) do
      local text = read(vim.fs.joinpath(dir, file))
      if text then
        local kind = M.module_kind(text)
        if kind then
          out[#out + 1] = { name = name, dir = dir, kind = kind, text = text }
        end
        return
      end
    end
  end
  look(root, "")
  for name, kind in vim.fs.dir(root) do
    if kind == "directory" and not name:match("^%.") and name ~= "build" and name ~= "gradle" then
      look(vim.fs.joinpath(root, name), name)
    end
  end
  table.sort(out, function(a, b)
    return a.name < b.name
  end)
  return out
end

---True when the Gradle project in `root` has an Android module.
function M.is_android(root)
  return root ~= nil and #M.modules(root) > 0
end

---The Android project folder above `dir` (default: the current file's
---folder, else the working directory), or nil.
---@param dir? string
---@return string?
function M.root(dir)
  dir = dir or require("codeart.run").search_dir()
  local rt = require("codeart.run_templates")
  local root = rt.find_root({ "settings.gradle.kts", "settings.gradle" }, dir)
    or rt.find_root({ "gradlew", "gradlew.bat" }, dir)
    or rt.find_root(BUILD_FILES, dir)
  if root and M.is_android(root) then
    return root
  end
  return nil
end

---The app module: config.android.module, else "app" when it is an
---application module, else the first application module.
function M.app_module(root)
  local modules = M.modules(root)
  local want = M.opts().module
  if want ~= "" then
    for _, m in ipairs(modules) do
      if m.name == want then
        return m
      end
    end
    return nil
  end
  for _, m in ipairs(modules) do
    if m.kind == "application" and m.name == "app" then
      return m
    end
  end
  for _, m in ipairs(modules) do
    if m.kind == "application" then
      return m
    end
  end
  return nil
end

local function quoted(text, key)
  return text:match(key .. "%s*=?%s*%(?%s*[\"']([%w%._]+)[\"']")
end

---The application id logcat and run use: config.android.package, else
---applicationId (then namespace) from the app module's build file, else
---the package attribute of its AndroidManifest.xml.
---@param root? string
---@return string?
function M.package(root)
  local configured = M.opts().package
  if configured ~= "" then
    return configured
  end
  root = root or M.root()
  local app = root and M.app_module(root)
  if not app then
    return nil
  end
  local id = quoted(app.text, "applicationId") or quoted(app.text, "namespace")
  if id then
    return id
  end
  local manifest = read(vim.fs.joinpath(app.dir, "src", "main", "AndroidManifest.xml"))
  return manifest and manifest:match('package%s*=%s*"([%w%._]+)"') or nil
end

-- ---------------------------------------------------------------------------
-- Gradle
-- ---------------------------------------------------------------------------

---./gradlew when the project has it, else gradle on PATH, else nil.
function M.gradle_program(root)
  local g = require("codeart.languages.util").wrapper(root, "gradlew", "gradle")
  if g == "gradle" and vim.fn.executable("gradle") == 0 then
    return nil
  end
  return g
end

---`kind` .. Variant ("assembleDebug"), with :<module>: in front when
---config.android.module is set.
---@param kind string assemble, install, uninstall, connected...
function M.variant_task(kind)
  local o = M.opts()
  local variant = o.variant ~= "" and o.variant or "debug"
  local task = kind .. variant:sub(1, 1):upper() .. variant:sub(2)
  if o.module ~= "" then
    task = ":" .. o.module .. ":" .. task
  end
  return task
end

---The tasks the picker and <leader>Rp offer: the variant's build and
---install, tests, lint, clean, a release bundle, then config.android.gradle_tasks.
function M.task_list()
  local list = {
    M.variant_task("assemble"),
    M.variant_task("install"),
    "test",
    "connectedAndroidTest",
    "lint",
    "clean",
    "bundleRelease",
  }
  for _, t in ipairs(M.opts().gradle_tasks) do
    if type(t) == "string" and t ~= "" and not vim.tbl_contains(list, t) then
      list[#list + 1] = t
    end
  end
  return list
end

local function base_name(task)
  return task:match("([^:]+)$") or task
end

---True for tasks that talk to a device (install..., uninstall...,
---connected...).
function M.needs_device(task)
  local b = base_name(task)
  return b:find("^install") ~= nil or b:find("^uninstall") ~= nil or b:find("^connected") ~= nil
end

---The overseer tag of a task: BUILD, RUN, TEST, CLEAN or nil.
function M.task_tag(task)
  local b = base_name(task)
  if b:find("^assemble") or b:find("^bundle") then
    return "BUILD"
  elseif b:find("^install") then
    return "RUN"
  elseif b:find("^test") or b:find("^connected") then
    return "TEST"
  elseif b == "clean" then
    return "CLEAN"
  end
  return nil
end

---Environment for Gradle: ANDROID_SERIAL for the picked device, and
---ANDROID_HOME when the SDK was found some other way than the environment
---(local.properties already tells Gradle).
function M.env(root)
  local env = {}
  if M.state.serial then
    env.ANDROID_SERIAL = M.state.serial
  end
  local sdk, source = M.sdk(root)
  if sdk and (source == "config.android.sdk" or source == "default location") then
    env.ANDROID_HOME = sdk
  end
  return env
end

local function not_android()
  warn(
    "Not in an Android project: no settings.gradle(.kts) or gradlew above "
      .. short(require("codeart.run").search_dir())
      .. " with a build file that applies com.android.application or com.android.library."
  )
end

---Run Gradle `tasks` (one string, several separated by spaces) in the
---project, through overseer (its task list opens) or in a terminal split.
---`on_done(ok)` runs when Gradle ends.
---@param tasks string
---@param on_done? fun(ok: boolean)
function M.gradle(tasks, on_done)
  local function fail()
    if on_done then
      on_done(false)
    end
  end
  local root = M.root()
  if not root then
    not_android()
    return fail()
  end
  local g = M.gradle_program(root)
  if not g then
    warn("No gradlew in " .. short(root) .. " and gradle is not on PATH.")
    return fail()
  end
  local cmd = vim.list_extend({ g }, vim.split(vim.trim(tasks), "%s+", { trimempty = true }))
  local name = "android: " .. vim.trim(tasks)
  local env = M.env(root)
  if require("codeart.run").enabled() then
    local overseer = require("overseer")
    local task = overseer.new_task({ cmd = cmd, cwd = root, env = env, name = name })
    if on_done then
      task:subscribe("on_complete", function(_, status)
        on_done(status == overseer.STATUS.SUCCESS)
        return true
      end)
    end
    task:start()
    if #vim.api.nvim_list_uis() > 0 then
      overseer.open({ enter = false })
    end
    return task
  end
  -- overseer is off: a terminal split.
  local win = vim.api.nvim_get_current_win()
  vim.cmd("botright 12new")
  local ok, job = pcall(vim.fn.jobstart, cmd, {
    term = true,
    cwd = root,
    -- jobstart() refuses an empty env table.
    env = next(env) and env or nil,
    on_exit = function(_, code)
      if on_done then
        vim.schedule(function()
          on_done(code == 0)
        end)
      end
    end,
  })
  if not ok or job <= 0 then
    warn("Could not start " .. table.concat(cmd, " ") .. (ok and "" or (": " .. tostring(job))))
    fail()
  end
  if vim.api.nvim_win_is_valid(win) then
    vim.api.nvim_set_current_win(win)
  end
end

---Run one Gradle task; tasks that need a device get one first.
function M.task(task)
  if M.needs_device(task) then
    return M.device(function()
      M.gradle(task)
    end)
  end
  return M.gradle(task)
end

local OTHER_TASK = "Another task..."

---Pick a Gradle task to run.
function M.pick_task()
  if not M.root() then
    return not_android()
  end
  local items = M.task_list()
  items[#items + 1] = OTHER_TASK
  vim.ui.select(items, { prompt = "Gradle task:" }, function(choice)
    if not choice then
      return
    end
    if choice == OTHER_TASK then
      vim.ui.input({ prompt = "Gradle task(s): " }, function(input)
        if input and vim.trim(input) ~= "" then
          M.task(input)
        end
      end)
      return
    end
    M.task(choice)
  end)
end

function M.build()
  return M.gradle(M.variant_task("assemble"))
end

function M.test()
  return M.gradle("test")
end

function M.install()
  return M.task(M.variant_task("install"))
end

-- overseer component "codeart_android_device": before an overseer task that
-- needs a device starts (install..., uninstall..., connected...; also when
-- it is rerun), pick the device the way the <leader>A keys do: the picked
-- device while it is connected, else the only connected one, else ask.
-- Gradle gets the serial as ANDROID_SERIAL. When no device is chosen, the
-- task does not start. overseer loads components with
-- require("overseer.component.<name>"), so it is provided through
-- package.preload instead of a file in lua/overseer/.
local DEVICE_COMPONENT = "codeart_android_device"

local function device_component()
  return {
    desc = "Pick the Android device before a Gradle task that needs one starts",
    editable = false,
    serializable = false,
    constructor = function()
      -- Set while the device is being picked, and for the start scheduled
      -- after the picker.
      local waiting, resolved = false, false
      return {
        on_pre_start = function(_, task)
          if resolved then
            -- The start scheduled after the picker: the device is known. The
            -- start after that (a rerun) checks the device again.
            resolved = false
            return
          end
          if waiting then
            return false
          end
          local gradle_task = task.metadata.android_task
          if not gradle_task or not M.needs_device(gradle_task) then
            return
          end
          local serial = M.connected_serial()
          if serial then
            task.env = vim.tbl_extend("force", task.env or {}, { ANDROID_SERIAL = serial })
            return
          end
          waiting = true
          M.device(function(picked)
            waiting = false
            task.env = vim.tbl_extend("force", task.env or {}, { ANDROID_SERIAL = picked })
            resolved = true
            -- After this start attempt has been refused.
            vim.schedule(function()
              if not task:is_disposed() then
                task:start()
              end
            end)
          end, function()
            waiting = false
            M.warn_not_started(task.name)
            if not task:is_disposed() then
              task:dispose(true)
            end
          end)
          return false
        end,
      }
    end,
  }
end

---The overseer template provider (registered from lua/codeart/plugins/overseer.lua).
function M.register(overseer)
  local module = "overseer.component." .. DEVICE_COMPONENT
  if not package.loaded[module] and not package.preload[module] then
    package.preload[module] = device_component
  end
  overseer.register_template({
    name = "codeart-android",
    generator = function(opts, cb)
      local root = M.root(opts.dir)
      local g = root and M.gradle_program(root)
      if not g then
        return cb({})
      end
      local ret = {}
      for _, task in ipairs(M.task_list()) do
        local tag = M.task_tag(task)
        local name = "android: " .. task
        ret[#ret + 1] = {
          name = name,
          tags = tag and { tag } or nil,
          builder = function()
            local defn = { cmd = { g, task }, cwd = root, env = M.env(root), name = name }
            if M.needs_device(task) then
              -- The device is picked when the task starts, also on a rerun.
              defn.components = { "default", DEVICE_COMPONENT }
              defn.metadata = { android_task = task }
            end
            return defn
          end,
        }
      end
      cb(ret)
    end,
  })
end

-- ---------------------------------------------------------------------------
-- Devices
-- ---------------------------------------------------------------------------

---Parse `adb devices -l`.
---@return { serial: string, state: string, model: string?, emulator: boolean }[]
function M.parse_devices(text)
  local out = {}
  for line in text:gmatch("[^\r\n]+") do
    local serial, state, rest = line:match("^(%S+)%s+(%S+)%s*(.*)$")
    if serial and serial ~= "List" and not serial:match("^%*") then
      out[#out + 1] = {
        serial = serial,
        state = state,
        model = rest:match("model:(%S+)"),
        emulator = serial:match("^emulator%-%d+$") ~= nil,
      }
    end
  end
  return out
end

---The devices adb sees, or nil and an error.
function M.devices(adb)
  local ok, res = pcall(function()
    return vim.system({ adb, "devices", "-l" }, { text = true }):wait(15000)
  end)
  if not ok then
    return nil, tostring(res)
  end
  if res.code ~= 0 then
    return nil, vim.trim((res.stderr or "") .. (res.stdout or ""))
  end
  return M.parse_devices(res.stdout or "")
end

local function device_label(d)
  local name = d.model and d.model:gsub("_", " ") or (d.emulator and "emulator" or "device")
  local s = d.serial .. "  " .. name
  if d.state ~= "device" then
    s = s .. "  (" .. d.state .. ")"
  end
  if d.serial == M.state.serial then
    s = s .. "  [in use]"
  end
  return s
end

---Pick the device to use from the connected ones (or start an emulator);
---`cb(serial)` after.
---@param on_cancel? fun() called when no device gets picked (cancelled, not ready, adb missing)
function M.pick_device(cb, on_cancel)
  local function cancel()
    if on_cancel then
      on_cancel()
    end
  end
  local adb = M.need("adb")
  if not adb then
    return cancel()
  end
  local list, err = M.devices(adb)
  if not list then
    warn("adb devices failed: " .. tostring(err))
    return cancel()
  end
  if #list == 0 then
    notify("No device is connected. Plug one in with USB debugging on, or start an emulator.")
  end
  local items = vim.deepcopy(list)
  items[#items + 1] = { start_emulator = true }
  vim.ui.select(items, {
    prompt = "Android device:",
    format_item = function(d)
      return d.start_emulator and "Start an emulator..." or device_label(d)
    end,
  }, function(d)
    if not d then
      return cancel()
    end
    if d.start_emulator then
      return M.emulator(nil, cb, on_cancel)
    end
    if d.state ~= "device" then
      warn(
        string.format(
          "%s is %s. %s",
          d.serial,
          d.state,
          d.state == "unauthorized" and "Allow USB debugging on the device, then pick it again."
            or "Reconnect it, then pick it again."
        )
      )
      return cancel()
    end
    M.state.serial = d.serial
    notify("Using " .. device_label(d))
    if cb then
      cb(d.serial)
    end
  end)
end

---`cb(serial)` with the device to use: the picked one while it is
---connected, else the only connected one, else ask.
---@param on_cancel? fun() called when no device gets picked
function M.device(cb, on_cancel)
  local adb = M.need("adb")
  if not adb then
    if on_cancel then
      on_cancel()
    end
    return
  end
  local serial = M.connected_serial(adb)
  if serial then
    return cb(serial)
  end
  M.pick_device(cb, on_cancel)
end

---An overseer task that needs a device was not started: no device was picked.
function M.warn_not_started(name)
  warn(name .. " was not started: no Android device was picked.")
end

---The device to use without asking, checked against `adb devices` now: the
---picked one while it is still connected (ready), else the only ready one
---(which becomes the picked one). nil when there is no such device, so the
---user has to pick; a picked device that disconnected is forgotten.
---@param adb? string
---@return string? serial
function M.connected_serial(adb)
  adb = adb or M.tool("adb", M.root())
  if not adb then
    return nil
  end
  local ready = vim.tbl_filter(function(d)
    return d.state == "device"
  end, M.devices(adb) or {})
  for _, d in ipairs(ready) do
    if d.serial == M.state.serial then
      return d.serial
    end
  end
  if #ready == 1 then
    M.state.serial = ready[1].serial
    return ready[1].serial
  end
  -- Several ready devices and none picked, or the picked one is gone.
  return nil
end

---Start the app (its launcher activity) on `serial`.
function M.launch(serial, pkg)
  local adb = M.need("adb")
  if not adb then
    return
  end
  vim.system(
    { adb, "-s", serial, "shell", "monkey", "-p", pkg, "-c", "android.intent.category.LAUNCHER", "1" },
    { text = true },
    function(res)
      vim.schedule(function()
        local out = vim.trim((res.stdout or "") .. "\n" .. (res.stderr or ""))
        if res.code ~= 0 or out:find("No activities found") or out:find("aborted") then
          warn(string.format("Could not start %s on %s:\n%s", pkg, serial, out))
        else
          notify(string.format("Started %s on %s", pkg, serial))
        end
      end)
    end
  )
end

---Install the variant on the device, then start the app.
function M.run()
  local root = M.root()
  if not root then
    return not_android()
  end
  local pkg = M.package(root)
  if not pkg then
    warn("No application id found in the app module's build file; set config.android.package.")
    return
  end
  M.device(function(serial)
    M.gradle(M.variant_task("install"), function(ok)
      if ok then
        M.launch(serial, pkg)
      else
        warn("The install failed, so " .. pkg .. " was not started. See the task output.")
      end
    end)
  end)
end

-- ---------------------------------------------------------------------------
-- Emulator
-- ---------------------------------------------------------------------------

---AVD names from `emulator -list-avds` (INFO and warning lines skipped).
function M.parse_avds(text)
  local out = {}
  for line in text:gmatch("[^\r\n]+") do
    line = vim.trim(line)
    if line:match("^[%w%._%-]+$") then
      out[#out + 1] = line
    end
  end
  return out
end

---The AVDs, or nil and an error.
function M.avds(emulator)
  local ok, res = pcall(function()
    return vim.system({ emulator, "-list-avds" }, { text = true }):wait(30000)
  end)
  if not ok then
    return nil, tostring(res)
  end
  if res.code ~= 0 then
    return nil, vim.trim((res.stderr or "") .. (res.stdout or ""))
  end
  return M.parse_avds(res.stdout or "")
end

---Poll adb until a new emulator has booted, then use it.
function M.wait_for_emulator(adb, before, avd, cb, on_cancel)
  local timer = assert(vim.uv.new_timer())
  local tries = 0
  local function finish()
    if not timer:is_closing() then
      timer:stop()
      timer:close()
    end
  end
  timer:start(
    2000,
    2000,
    vim.schedule_wrap(function()
      if timer:is_closing() then
        return
      end
      tries = tries + 1
      for _, d in ipairs(M.devices(adb) or {}) do
        if d.emulator and not before[d.serial] and d.state == "device" then
          local res = vim
            .system({ adb, "-s", d.serial, "shell", "getprop", "sys.boot_completed" }, { text = true })
            :wait(5000)
          if vim.trim(res.stdout or "") == "1" then
            finish()
            M.state.serial = d.serial
            notify(string.format("%s has booted (%s) and is now the device.", avd, d.serial))
            if cb then
              cb(d.serial)
            end
          end
          return
        end
      end
      if tries >= 120 then
        finish()
        warn("The emulator has not booted after 4 minutes. Pick it with " .. M.prefix .. "d when it is up.")
        if on_cancel then
          on_cancel()
        end
      end
    end)
  )
end

---Start the AVD `name` (asks when nil), detached from Neovim. Once it has
---booted it becomes the device and `cb(serial)` runs.
---@param on_cancel? fun() called when no emulator gets started or booted
function M.emulator(name, cb, on_cancel)
  local function cancel()
    if on_cancel then
      on_cancel()
    end
  end
  local emulator = M.need("emulator")
  if not emulator then
    return cancel()
  end
  local function start(avd)
    local adb = M.tool("adb", M.root())
    local before = {}
    for _, d in ipairs(adb and M.devices(adb) or {}) do
      before[d.serial] = true
    end
    local cmd = vim.list_extend({ emulator, "-avd", avd }, vim.deepcopy(M.opts().emulator_args))
    local ok, err = pcall(vim.system, cmd, { detach = true, stdout = false, stderr = false })
    if not ok then
      warn("Could not start the emulator: " .. tostring(err))
      return cancel()
    end
    notify(string.format("Starting the %s emulator. It becomes the device once it has booted.", avd))
    if adb then
      M.wait_for_emulator(adb, before, avd, cb, on_cancel)
    else
      cancel()
    end
  end
  if name and name ~= "" then
    return start(name)
  end
  local avds, err = M.avds(emulator)
  if not avds then
    warn("emulator -list-avds failed: " .. tostring(err))
    return cancel()
  end
  if #avds == 0 then
    warn("No Android virtual devices. Create one in Android Studio's Device Manager or with avdmanager create avd.")
    return cancel()
  end
  vim.ui.select(avds, { prompt = "Start an emulator:" }, function(avd)
    if avd then
      start(avd)
    else
      cancel()
    end
  end)
end

-- ---------------------------------------------------------------------------
-- Logcat
-- ---------------------------------------------------------------------------

M.LOGCAT_BUFFER = "codeart://android-logcat"

-- Highlight of a line by priority (I has none).
M.LOGCAT_HL = {
  V = "Comment",
  D = "Comment",
  W = "DiagnosticWarn",
  E = "DiagnosticError",
  F = "DiagnosticError",
}

local ns = vim.api.nvim_create_namespace("codeart-android-logcat")

---Parse a `logcat -v threadtime` line.
---@return string? pid, string? tid, string? level, string? tag, string? message
function M.parse_logcat_line(line)
  return line:match("^%d+%-%d+%s+[%d:%.]+%s+(%d+)%s+(%d+)%s+(%a)%s+(.-)%s*:%s?(.*)$")
end

---Whether `line` passes the filter `f` ({ package = string?, pids = set }).
---With a package only lines of its processes stay; ActivityManager's
---"Start proc <pid>:<package>" lines add the new process when the app
---(re)starts, so a restart keeps being followed.
function M.logcat_keep(f, line)
  local pid, _, _, tag, msg = M.parse_logcat_line(line)
  if not pid then
    return f.package == nil and line ~= ""
  end
  if not f.package then
    return true
  end
  if tag == "ActivityManager" or tag == "ActivityTaskManager" then
    local p, proc = msg:match("Start proc (%d+):([^/%s]+)")
    if p and (proc == f.package or proc:sub(1, #f.package + 1) == f.package .. ":") then
      f.pids[p] = true
    end
  end
  return f.pids[pid] == true
end

---The logcat buffer, or nil.
function M.logcat_buf()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(buf) and vim.api.nvim_buf_get_name(buf) == M.LOGCAT_BUFFER then
      return buf
    end
  end
  return nil
end

local function logcat_buffer()
  local buf = M.logcat_buf()
  if buf then
    return buf
  end
  buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_name(buf, M.LOGCAT_BUFFER)
  vim.bo[buf].bufhidden = "hide"
  vim.bo[buf].swapfile = false
  vim.bo[buf].filetype = "codeart-logcat"
  vim.bo[buf].modifiable = false
  vim.keymap.set("n", "q", "<Cmd>close<CR>", { buffer = buf, desc = "Close the logcat window" })
  vim.keymap.set("n", "<C-c>", function()
    M.logcat_stop()
  end, { buffer = buf, desc = "Stop logcat" })
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    callback = function()
      M.logcat_stop(true)
    end,
  })
  return buf
end

---Show the logcat buffer in a split at the bottom (the cursor stays).
function M.logcat_show()
  local buf = logcat_buffer()
  if #vim.fn.win_findbuf(buf) > 0 then
    return buf
  end
  local win = vim.api.nvim_get_current_win()
  vim.cmd("botright 15split")
  vim.api.nvim_win_set_buf(0, buf)
  vim.wo.number = false
  vim.wo.wrap = false
  if vim.api.nvim_win_is_valid(win) then
    vim.api.nvim_set_current_win(win)
  end
  return buf
end

---Add `lines` at the end of the logcat buffer (oldest lines dropped past
---config.android.logcat_max_lines). Windows whose cursor was on the last
---line follow the new lines.
function M.logcat_append(buf, lines)
  if not vim.api.nvim_buf_is_valid(buf) or #lines == 0 then
    return
  end
  local count = vim.api.nvim_buf_line_count(buf)
  local empty = count == 1 and vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] == ""
  local follow = {}
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    if vim.api.nvim_win_get_cursor(win)[1] >= count then
      follow[#follow + 1] = win
    end
  end
  local start = empty and 0 or count
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, start, empty and 1 or count, false, lines)
  for i, line in ipairs(lines) do
    local _, _, level = M.parse_logcat_line(line)
    local hl = level and M.LOGCAT_HL[level]
    if hl then
      vim.api.nvim_buf_set_extmark(buf, ns, start + i - 1, 0, { line_hl_group = hl })
    end
  end
  local max = tonumber(M.opts().logcat_max_lines) or DEFAULTS.logcat_max_lines
  local total = vim.api.nvim_buf_line_count(buf)
  if max > 0 and total > max then
    vim.api.nvim_buf_set_lines(buf, 0, total - max, false, {})
  end
  vim.bo[buf].modifiable = false
  local last = vim.api.nvim_buf_line_count(buf)
  for _, win in ipairs(follow) do
    vim.api.nvim_win_set_cursor(win, { last, 0 })
  end
end

---True while logcat runs.
function M.logcat_running()
  return M.state.logcat ~= nil
end

---The logcat command line: the last 1000 lines, then new ones, at `level`
---and up. When following one app, ActivityManager stays at I so its
---"Start proc" lines (the app's new process ids) come through.
function M.logcat_cmd(adb, serial, level, follow_app)
  local cmd = { adb, "-s", serial, "logcat", "-v", "threadtime", "-T", "1000" }
  if follow_app and (level == "W" or level == "E" or level == "F") then
    cmd[#cmd + 1] = "ActivityManager:I"
  end
  cmd[#cmd + 1] = "*:" .. level
  return cmd
end

---Start logcat for the app on the device, at `level` and up (default
---config.android.logcat_level). Shows the buffer when it already runs.
function M.logcat_start(level)
  if M.logcat_running() then
    M.logcat_show()
    return
  end
  level = (level or M.opts().logcat_level or "I"):upper()
  if not vim.tbl_contains(M.LEVELS, level) then
    warn(string.format("Unknown logcat level %q. Use one of %s.", level, table.concat(M.LEVELS, ", ")))
    return
  end
  M.device(function(serial)
    local adb = M.need("adb")
    if not adb then
      return
    end
    local pkg = M.package()
    local filter = { package = pkg, pids = {} }
    if pkg then
      local res = vim.system({ adb, "-s", serial, "shell", "pidof", pkg }, { text = true }):wait(5000)
      for pid in (res.stdout or ""):gmatch("%d+") do
        filter.pids[pid] = true
      end
    else
      warn("No application id found (set config.android.package), so logcat shows every app.")
    end
    local buf = M.logcat_show()
    M.logcat_append(buf, {
      string.format(
        "-- logcat %s on %s, %s and up (%s stops) --",
        pkg or "(every app)",
        serial,
        level,
        M.prefix .. "l"
      ),
    })
    local pending = ""
    -- Set by M.logcat_stop: output still queued from this job is dropped.
    local entry = { buf = buf, serial = serial, package = pkg, level = level, filter = filter, stopped = false }
    local job
    local ok, err = pcall(function()
      job = vim.system(M.logcat_cmd(adb, serial, level, pkg ~= nil), {
        text = true,
        stdout = function(_, data)
          if not data then
            return
          end
          local lines = vim.split(pending .. data, "\n", { plain = true })
          pending = table.remove(lines)
          local keep = {}
          for _, line in ipairs(lines) do
            line = line:gsub("\r$", "")
            if M.logcat_keep(filter, line) then
              keep[#keep + 1] = line
            end
          end
          if #keep > 0 then
            vim.schedule(function()
              if not entry.stopped then
                M.logcat_append(buf, keep)
              end
            end)
          end
        end,
        stderr = false,
      }, function(res)
        vim.schedule(function()
          local current = M.state.logcat
          if current and current.job == job then
            M.state.logcat = nil
            M.logcat_append(buf, { string.format("-- logcat ended (exit %d) --", res.code) })
          end
        end)
      end)
    end)
    if not ok then
      warn("Could not start logcat: " .. tostring(err))
      return
    end
    entry.job = job
    M.state.logcat = entry
  end)
end

---Stop logcat (the buffer stays).
function M.logcat_stop(quiet)
  local lc = M.state.logcat
  if not lc then
    if not quiet then
      notify("logcat is not running.")
    end
    return false
  end
  M.state.logcat = nil
  lc.stopped = true
  pcall(function()
    lc.job:kill(15)
  end)
  if vim.api.nvim_buf_is_valid(lc.buf) then
    M.logcat_append(lc.buf, { "-- logcat stopped --" })
  end
  if not quiet then
    notify("Stopped logcat.")
  end
  return true
end

function M.logcat_toggle()
  if M.logcat_running() then
    M.logcat_stop()
  else
    M.logcat_start()
  end
end

---Empty the logcat buffer (logcat keeps running).
function M.logcat_clear()
  local buf = M.logcat_buf()
  if not buf then
    return
  end
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, {})
  vim.bo[buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
end

-- ---------------------------------------------------------------------------
-- Info, keys and the command
-- ---------------------------------------------------------------------------

---What CodeArt found: SDK, tools, project, module, package and device.
function M.info_lines()
  local root = M.root()
  local sdk, source = M.sdk(root)
  local adb, emulator = M.tool("adb", root), M.tool("emulator", root)
  local app = root and M.app_module(root)
  local lines = {
    "SDK: " .. (sdk and (short(sdk) .. " (" .. source .. ")") or "not found (set ANDROID_HOME)"),
    "adb: " .. (adb and short(adb) or "not found"),
    "emulator: " .. (emulator and short(emulator) or "not found"),
    "Project: " .. (root and short(root) or "none here"),
  }
  if root then
    lines[#lines + 1] = "App module: " .. (app and (app.name == "" and "(root)" or app.name) or "none")
    lines[#lines + 1] = "Application id: " .. (M.package(root) or "unknown (set config.android.package)")
    lines[#lines + 1] = "Gradle: " .. (M.gradle_program(root) or "no gradlew and no gradle on PATH")
  end
  lines[#lines + 1] = "Device: " .. (M.state.serial or "none picked (" .. M.prefix .. "d)")
  lines[#lines + 1] = "logcat: "
    .. (M.state.logcat and (M.state.logcat.level .. " and up on " .. M.state.logcat.serial) or "not running")
  return lines
end

function M.info()
  notify(table.concat(M.info_lines(), "\n"))
end

M.key_list = {
  { "g", "pick_task", "Android: run a Gradle task" },
  { "b", "build", "Android: build (assemble<Variant>)" },
  { "i", "install", "Android: install on the device" },
  { "r", "run", "Android: install and start the app" },
  { "t", "test", "Android: unit tests (gradle test)" },
  { "d", "pick_device", "Android: pick the device" },
  { "e", "emulator", "Android: start an emulator" },
  { "l", "logcat_toggle", "Android: logcat (start / stop)" },
  { "c", "logcat_clear", "Android: clear the logcat buffer" },
  { "I", "info", "Android: SDK, project and device" },
}

-- :CodeArtAndroid <action>, in the order shown by completion.
M.actions = {
  { "gradle", "Run a Gradle task: `gradle` asks, `gradle <task> ...` runs those" },
  { "build", "Build the variant (assemble<Variant>)" },
  { "install", "Install the variant on the device" },
  { "run", "Install the variant and start the app" },
  { "test", "Run the unit tests (gradle test)" },
  { "devices", "Pick the device" },
  { "emulator", "Start an emulator: `emulator` asks, `emulator <avd>` starts that one" },
  { "logcat", "Start logcat: `logcat` at config.android.logcat_level, `logcat W` from W up" },
  { "stop", "Stop logcat" },
  { "clear", "Clear the logcat buffer" },
  { "info", "Show the SDK, project, application id and device" },
}

function M.dispatch(args)
  local action, rest = vim.trim(args or ""):match("^(%S*)%s*(.-)$")
  if action == "" then
    return M.pick_task()
  end
  if action == "gradle" then
    return rest ~= "" and M.task(rest) or M.pick_task()
  elseif action == "build" then
    return M.build()
  elseif action == "install" then
    return M.install()
  elseif action == "run" then
    return M.run()
  elseif action == "test" then
    return M.test()
  elseif action == "devices" then
    return M.pick_device()
  elseif action == "emulator" then
    return M.emulator(rest ~= "" and rest or nil)
  elseif action == "logcat" then
    return M.logcat_start(rest ~= "" and rest or nil)
  elseif action == "stop" then
    return M.logcat_stop()
  elseif action == "clear" then
    return M.logcat_clear()
  elseif action == "info" then
    return M.info()
  end
  warn(string.format(
    "Unknown :CodeArtAndroid action %q. Use one of: %s.",
    action,
    table.concat(
      vim.tbl_map(function(a)
        return a[1]
      end, M.actions),
      ", "
    )
  ))
end

local function complete(lead, line)
  local words = vim.split(line, "%s+", { trimempty = true })
  local nth = #words + (line:match("%s$") and 1 or 0)
  local list
  if nth <= 2 then
    list = vim.tbl_map(function(a)
      return a[1]
    end, M.actions)
  elseif words[2] == "logcat" then
    list = M.LEVELS
  elseif words[2] == "gradle" then
    list = M.task_list()
  elseif words[2] == "emulator" then
    local emulator = M.tool("emulator", M.root())
    list = emulator and M.avds(emulator) or {}
  else
    list = {}
  end
  return vim.tbl_filter(function(s)
    return s:find(lead, 1, true) == 1
  end, list)
end

---The <leader>A keys and :CodeArtAndroid (lua/codeart/maps.lua calls this
---when config.extras.android is on).
function M.setup()
  for _, k in ipairs(M.key_list) do
    vim.keymap.set("n", M.prefix .. k[1], function()
      M[k[2]]()
    end, { desc = k[3] })
  end
  vim.api.nvim_create_user_command("CodeArtAndroid", function(opts)
    M.dispatch(opts.args)
  end, {
    nargs = "*",
    complete = complete,
    desc = "Android: Gradle tasks, devices, logcat and the emulator",
  })
end

-- ---------------------------------------------------------------------------
-- :checkhealth codeart
-- ---------------------------------------------------------------------------

local function first_line(cmd)
  local ok, res = pcall(function()
    return vim.system(cmd, { text = true }):wait(10000)
  end)
  if not ok or res.code ~= 0 then
    return nil
  end
  return ((res.stdout or "") .. (res.stderr or "")):match("[^\r\n]+")
end

---The JDK Gradle will use: JAVA_HOME, else java on PATH (when it runs).
function M.java()
  local home = vim.env.JAVA_HOME
  if home and home ~= "" and is_dir(home) then
    return "JAVA_HOME=" .. short(home)
  end
  if vim.fn.executable("java") == 1 and first_line({ "java", "-version" }) then
    return "java on PATH (" .. first_line({ "java", "-version" }) .. ")"
  end
  return nil
end

---Android Studio's own JDK, which Gradle can use (JAVA_HOME).
function M.studio_jdk()
  local candidates = {}
  if vim.fn.has("mac") == 1 then
    candidates = { "/Applications/Android Studio.app/Contents/jbr/Contents/Home" }
  elseif M.is_win then
    candidates = { (vim.env.ProgramFiles or "C:\\Program Files") .. "\\Android\\Android Studio\\jbr" }
  else
    candidates = { "/opt/android-studio/jbr", vim.fs.joinpath(vim.uv.os_homedir() or "", "android-studio", "jbr") }
  end
  for _, dir in ipairs(candidates) do
    if is_dir(dir) then
      return dir
    end
  end
  return nil
end

---The "Android extra" section of :checkhealth codeart (only when it is on).
function M.health()
  local health = vim.health
  health.start("Android extra")
  local root = M.root(vim.fn.getcwd())
  for _, var in ipairs({ "ANDROID_HOME", "ANDROID_SDK_ROOT" }) do
    local v = vim.env[var]
    if v and v ~= "" and not is_dir(v) then
      health.warn(var .. " is set to " .. v .. ", which is not a folder")
    end
  end
  local sdk, source = M.sdk(root)
  if sdk then
    health.ok(string.format("Android SDK: %s (%s)", short(sdk), source))
  else
    health.warn("No Android SDK found", {
      "Set ANDROID_HOME (or ANDROID_SDK_ROOT) to the SDK folder, or config.android.sdk",
      "Android Studio installs it and shows the folder in Settings > Languages & Frameworks > Android SDK;"
        .. " without Android Studio use the command-line tools' sdkmanager",
    })
  end

  local adb = M.tool("adb", root)
  if adb then
    health.ok("adb: " .. short(adb) .. " (" .. (first_line({ adb, "version" }) or "?") .. ")")
  else
    health.warn(M.missing_hint("adb", root))
  end

  local emulator = M.tool("emulator", root)
  if emulator then
    local avds = M.avds(emulator) or {}
    if #avds > 0 then
      health.ok(string.format("emulator: %s, virtual devices: %s", short(emulator), table.concat(avds, ", ")))
    else
      health.info(
        "emulator: " .. short(emulator) .. ", no virtual devices yet (Android Studio's Device Manager or avdmanager)"
      )
    end
  else
    health.info(M.missing_hint("emulator", root) .. " Only " .. M.prefix .. "e needs it.")
  end

  local java = M.java()
  if java then
    health.ok("JDK for Gradle: " .. java)
  else
    local studio = M.studio_jdk()
    health.warn("No JDK found for Gradle", {
      studio and ("Android Studio has one: set JAVA_HOME to " .. studio)
        or "Install a JDK (17 or newer) and set JAVA_HOME",
    })
  end

  if root then
    local app = M.app_module(root)
    health.ok(
      string.format(
        "Android project in the working directory: %s, app module %s, application id %s, %s",
        short(root),
        app and (app.name == "" and "(root)" or app.name) or "none",
        M.package(root) or "unknown (set config.android.package)",
        M.gradle_program(root) and "Gradle found" or "no gradlew and no gradle on PATH"
      )
    )
  else
    health.info("The working directory is not an Android project; run :checkhealth codeart in one to check it")
  end

  local names = require("codeart.languages").names or {}
  if not vim.tbl_contains(names, "kotlin") and not vim.tbl_contains(names, "java") then
    health.info(
      'Add "kotlin" (and "java") to `languages` for completion, diagnostics and tests in Android sources (:CodeArtLanguages)'
    )
  end
  if not require("codeart.run").enabled() then
    health.info("overseer is off (disable_plugins.overseer), so Gradle tasks run in a terminal split")
  end
end

return M
