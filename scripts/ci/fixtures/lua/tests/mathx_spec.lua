-- One passing and one failing test (scripts/ci/neotest_fixtures.lua
-- expects exactly that).
local mathx = require("mathx")

describe("mathx", function()
  it("adds", function()
    assert.are.same(4, mathx.add(2, 2))
  end)

  it("fails on purpose", function()
    assert.are.same(5, mathx.add(2, 2))
  end)
end)
