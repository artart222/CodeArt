package fixture

import "testing"

// One passing and one failing test (scripts/ci/neotest_fixtures.lua
// expects exactly that).
func TestAdds(t *testing.T) {
	if Add(2, 2) != 4 {
		t.Fatal("2 + 2 should be 4")
	}
}

func TestFailsOnPurpose(t *testing.T) {
	if Add(2, 2) != 5 {
		t.Fatal("fails on purpose")
	}
}
