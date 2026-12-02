local flash = require("codeart.utils").safe_require("flash")
if not flash then
  return
end

-- Only the s / S keys (lua/codeart/extras.lua). f, t, F, T and / stay as Vim
-- has them unless you turn these back on in config.flash.
flash.setup(require("codeart.extras").opts("flash", {
  modes = {
    char = { enabled = false },
    search = { enabled = false },
  },
}))

return flash
