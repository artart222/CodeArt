<?php

use Fixture\Math;
use PHPUnit\Framework\TestCase;

// One passing and one failing test (scripts/ci/neotest_fixtures.lua
// expects exactly that).
final class MathTest extends TestCase
{
    public function testAdds(): void
    {
        $this->assertSame(4, Math::add(2, 2));
    }

    public function testFailsOnPurpose(): void
    {
        $this->assertSame(5, Math::add(2, 2));
    }
}
