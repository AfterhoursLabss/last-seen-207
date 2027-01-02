import 'package:flutter/widgets.dart';

const List<String> _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const List<String> _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// "9:42 PM", or "21:42" when the phone shows 24 hours.
String formatTime(BuildContext context, DateTime time) {
  final minute = '${time.minute}'.padLeft(2, '0');
  if (MediaQuery.alwaysUse24HourFormatOf(context)) {
    return '${'${time.hour}'.padLeft(2, '0')}:$minute';
  }
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  return '$hour:$minute ${time.hour < 12 ? 'AM' : 'PM'}';
}

/// "Tuesday, 8 September".
String formatDay(DateTime day) =>
    '${_weekdays[day.weekday - 1]}, ${day.day} ${_months[day.month - 1]}';

/// "8 Sep".
String formatShortDay(DateTime day) =>
    '${day.day} ${_months[day.month - 1].substring(0, 3)}';

/// "0:16". For recordings and calls.
String formatLength(Duration length) {
  final seconds = (length.inSeconds % 60).toString().padLeft(2, '0');
  return '${length.inMinutes}:$seconds';
}

/// Whether two moments are on the same day.
bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
