package fixture

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Test

// One passing and one failing test (scripts/ci/neotest_fixtures.lua
// expects exactly that).
class MathTest {
    @Test
    fun adds() {
        assertEquals(4, add(2, 2))
    }

    @Test
    fun failsOnPurpose() {
        assertEquals(5, add(2, 2))
    }
}
