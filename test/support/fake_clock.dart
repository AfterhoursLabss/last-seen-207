import 'package:last_seen_207/engine/clock.dart';

/// A clock that only moves when a test moves it.
class FakeClock implements Clock {
  /// Starts at [time], or at the moment Episode 1 begins.
  FakeClock([DateTime? time]) : time = time ?? DateTime(2027, 1, 5, 2, 7);

  /// The current moment.
  DateTime time;

  @override
  DateTime now() => time;

  /// Moves the clock forward.
  void advance(Duration duration) => time = time.add(duration);
}
