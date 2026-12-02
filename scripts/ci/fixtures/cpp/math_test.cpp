// One passing and one failing test (scripts/ci/neotest_fixtures.lua
// expects exactly that).
#include <gtest/gtest.h>

static int add(int a, int b) { return a + b; }

TEST(Math, Adds) { EXPECT_EQ(add(2, 2), 4); }

TEST(Math, FailsOnPurpose) { EXPECT_EQ(add(2, 2), 5); }
