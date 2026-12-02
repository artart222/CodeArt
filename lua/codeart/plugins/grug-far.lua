local grug_far = require("codeart.utils").safe_require("grug-far")
if not grug_far then
  return
end

grug_far.setup(require("codeart.extras").opts("grug_far", {}))

return grug_far
