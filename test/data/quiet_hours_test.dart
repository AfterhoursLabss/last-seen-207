import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/data/quiet_hours.dart';

void main() {
  DateTime at(int day, int hour, [int minute = 0]) =>
      DateTime(2027, 1, day, hour, minute);

  test('by default nothing arrives between 22:00 and 08:00', () {
    const quiet = QuietHours();
    expect(quiet.delay(at(5, 21, 59)), at(5, 21, 59));
    expect(quiet.delay(at(5, 22)), at(6, 8));
    expect(quiet.delay(at(5, 23, 30)), at(6, 8));
    expect(quiet.delay(at(6, 2, 7)), at(6, 8));
    expect(quiet.delay(at(6, 7, 59)), at(6, 8));
    expect(quiet.delay(at(6, 8)), at(6, 8));
    expect(quiet.delay(at(6, 12)), at(6, 12));
  });

  test('hours within one day', () {
    const quiet = QuietHours(start: 9, end: 17);
    expect(quiet.delay(at(5, 8, 59)), at(5, 8, 59));
    expect(quiet.delay(at(5, 9)), at(5, 17));
    expect(quiet.delay(at(5, 16, 59)), at(5, 17));
    expect(quiet.delay(at(5, 17)), at(5, 17));
    expect(quiet.delay(at(5, 2)), at(5, 2));
  });

  test('until midnight, and from midnight', () {
    expect(
      const QuietHours(start: 20, end: 0).delay(at(31, 21)),
      DateTime(2027, 2),
    );
    expect(const QuietHours(start: 20, end: 0).contains(at(5, 0)), isFalse);
    expect(const QuietHours(start: 0, end: 6).delay(at(5, 0, 1)), at(5, 6));
  });

  test('nothing is quiet when it is off', () {
    expect(const QuietHours(isOn: false).contains(at(5, 3)), isFalse);
  });
}
