using Xunit;

namespace Fixture.Tests;

// One passing and one failing test (scripts/ci/neotest_fixtures.lua
// expects exactly that).
public class MathTests
{
    [Fact]
    public void Adds() => Assert.Equal(4, 2 + 2);

    [Fact]
    public void FailsOnPurpose() => Assert.Equal(5, 2 + 2);
}
