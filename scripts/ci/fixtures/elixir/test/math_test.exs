defmodule Fixture.MathTest do
  use ExUnit.Case

  # One passing and one failing test (scripts/ci/neotest_fixtures.lua
  # expects exactly that).
  test "adds" do
    assert Fixture.Math.add(2, 2) == 4
  end

  test "fails on purpose" do
    assert Fixture.Math.add(2, 2) == 5
  end
end
