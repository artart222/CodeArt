# One passing and one failing test (scripts/ci/neotest_fixtures.lua
# expects exactly that). unittest style, so it runs with pytest or unittest.
import unittest


class TestMath(unittest.TestCase):
    def test_adds(self):
        self.assertEqual(2 + 2, 4)

    def test_fails_on_purpose(self):
        self.assertEqual(2 + 2, 5)


if __name__ == "__main__":
    unittest.main()
