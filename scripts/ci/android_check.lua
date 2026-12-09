-- The Android extra against a real SDK and a real Gradle build (CI:
-- .github/workflows/android.yml). Runs inside CodeArt with
-- config.extras.android on:
--
--   ANDROID_FIXTURE=scripts/ci/fixtures/android nvim --headless -c "luafile scripts/ci/android_check.lua"
--
-- Checks that the SDK, adb and the emulator are found where the runner has
-- them (ANDROID_HOME), that `adb devices` and `emulator -list-avds` run,
-- that the application id is read from the fixture, and that
-- `assembleDebug` started by the extra (through overseer) builds the APK.
-- Exits 1 when a check fails.

local fixture = vim.fn.fnamemodify(assert(vim.env.ANDROID_FIXTURE, "set ANDROID_FIXTURE"), ":p"):gsub("[/\\]$", "")
local failures = 0

local function check(cond, what)
  print((cond and "ok    " or "FAIL  ") .. what)
  if not cond then
    failures = failures + 1
  end
end

local notes = {}
vim.notify = function(msg)
  notes[#notes + 1] = tostring(msg)
end

local android = require("codeart.android")
vim.cmd.edit(vim.fs.joinpath(fixture, "app", "src", "main", "java", "dev", "codeart", "hello", "MainActivity.java"))

local root = android.root()
check(root ~= nil and vim.uv.fs_realpath(root) == vim.uv.fs_realpath(fixture), "Android project: " .. tostring(root))
local sdk, source = android.sdk(root)
check(sdk ~= nil, string.format("Android SDK: %s (%s)", tostring(sdk), tostring(source)))
local adb = android.tool("adb", root)
check(adb ~= nil, "adb: " .. tostring(adb))
if adb then
  local devices, err = android.devices(adb)
  check(devices ~= nil, string.format("adb devices runs (%s)", devices and (#devices .. " device(s)") or tostring(err)))
end
local emulator = android.tool("emulator", root)
if emulator then
  local avds, err = android.avds(emulator)
  check(avds ~= nil, string.format("emulator -list-avds runs (%s)", avds and (#avds .. " AVD(s)") or tostring(err)))
else
  print("skip  no emulator package in the SDK")
end
check(android.package(root) == "dev.codeart.hello", "application id: " .. tostring(android.package(root)))

local done, built
local task = android.gradle("assembleDebug", function(ok)
  done, built = true, ok
end)
vim.wait(30 * 60 * 1000, function()
  return done
end, 1000)
check(built == true, "assembleDebug through the extra")
local apk = vim.fs.joinpath(fixture, "app", "build", "outputs", "apk", "debug", "app-debug.apk")
check(vim.uv.fs_stat(apk) ~= nil, "app-debug.apk")

if failures > 0 then
  if task and task.get_bufnr and task:get_bufnr() and vim.api.nvim_buf_is_valid(task:get_bufnr()) then
    print("\nGradle output:\n" .. table.concat(vim.api.nvim_buf_get_lines(task:get_bufnr(), 0, -1, false), "\n"))
  end
  if #notes > 0 then
    print("\nNotifications:\n" .. table.concat(notes, "\n"))
  end
  vim.cmd("cquit 1")
end
vim.cmd("qa!")
