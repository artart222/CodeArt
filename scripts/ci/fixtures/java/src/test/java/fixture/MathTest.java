package fixture;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;

// One passing and one failing test (scripts/ci/neotest_fixtures.lua
// expects exactly that).
class MathTest {
    @Test
    void adds() {
        assertEquals(4, 2 + 2);
    }

    @Test
    void failsOnPurpose() {
        assertEquals(5, 2 + 2);
    }
}
