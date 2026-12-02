require_relative "../lib/math_x"

# One passing and one failing test (scripts/ci/neotest_fixtures.lua
# expects exactly that).
RSpec.describe MathX do
  it "adds" do
    expect(MathX.add(2, 2)).to eq(4)
  end

  it "fails on purpose" do
    expect(MathX.add(2, 2)).to eq(5)
  end
end
