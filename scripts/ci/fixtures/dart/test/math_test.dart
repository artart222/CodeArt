import 'package:fixture/math.dart';
import 'package:test/test.dart';

// One passing and one failing test (scripts/ci/neotest_fixtures.lua
// expects exactly that).
void main() {
  test('adds', () {
    expect(add(2, 2), 4);
  });

  test('fails on purpose', () {
    expect(add(2, 2), 5);
  });
}
