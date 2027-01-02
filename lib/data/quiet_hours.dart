import 'package:flutter/foundation.dart';

/// The hours in which no notification arrives, in the phone's local time.
@immutable
final class QuietHours {
  /// Creates quiet hours. By default they are on, from 22:00 to 08:00.
  const QuietHours({this.isOn = true, this.start = 22, this.end = 8});

  /// Whether they are used.
  final bool isOn;

  /// The hour they begin, from 0 to 23.
  final int start;

  /// The hour they end, from 0 to 23. When it is not after [start], it is on
  /// the next day.
  final int end;

  /// The same hours with some values changed.
  QuietHours copyWith({bool? isOn, int? start, int? end}) => QuietHours(
    isOn: isOn ?? this.isOn,
    start: start ?? this.start,
    end: end ?? this.end,
  );

  /// Whether [time] is inside the quiet hours.
  bool contains(DateTime time) {
    if (!isOn || start == end) return false;
    final hour = time.hour;
    return start < end
        ? hour >= start && hour < end
        : hour >= start || hour < end;
  }

  /// [time], or the end of the quiet hours when [time] is inside them.
  DateTime delay(DateTime time) {
    if (!contains(time)) return time;
    final isNextDay = time.hour >= end;
    return DateTime(time.year, time.month, time.day + (isNextDay ? 1 : 0), end);
  }

  @override
  bool operator ==(Object other) =>
      other is QuietHours &&
      other.isOn == isOn &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(isOn, start, end);
}
