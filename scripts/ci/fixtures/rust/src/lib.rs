pub fn add(a: i32, b: i32) -> i32 {
    a + b
}

// One passing and one failing test (scripts/ci/neotest_fixtures.lua
// expects exactly that).
#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn adds() {
        assert_eq!(add(2, 2), 4);
    }

    #[test]
    fn fails_on_purpose() {
        assert_eq!(add(2, 2), 5);
    }
}
