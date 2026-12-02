// One passing and one failing test (scripts/ci/neotest_fixtures.lua
// expects exactly that).
import { describe, it, expect } from "vitest";
describe("math", () => {
  it("adds", () => {
    expect(2 + 2).toBe(4);
  });

  it("fails on purpose", () => {
    expect(2 + 2).toBe(5);
  });
});
