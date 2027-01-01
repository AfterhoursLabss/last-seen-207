import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/features/call/captions.dart';

void main() {
  test('captions are in order, and the last one starts before the end', () {
    const total = Duration(seconds: 20);
    final starts = captionStarts([
      'Hi.',
      'A much longer line. ' * 4,
      'Bye.',
    ], total);
    expect(starts, hasLength(3));
    expect(starts.first, lessThan(const Duration(seconds: 1)));
    expect(starts, [...starts]..sort());
    expect(starts.last, lessThan(total));
  });

  test('a longer line stays longer', () {
    final starts = captionStarts([
      'Short.',
      'A much longer line than that.',
      'End.',
    ], const Duration(seconds: 20));
    expect(starts[2] - starts[1], greaterThan(starts[1] - starts[0]));
  });

  test('a call without lines has no captions', () {
    expect(captionStarts([], const Duration(seconds: 5)), isEmpty);
  });
}
