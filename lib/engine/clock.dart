/// Where the engine gets the time from.
///
/// Nothing else in the app calls [DateTime.now], so tests can pass a fake
/// clock and a four-minute wait takes no time.
abstract interface class Clock {
  /// The current moment.
  DateTime now();
}

/// The phone's own clock.
final class SystemClock implements Clock {
  /// Creates the system clock.
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}
