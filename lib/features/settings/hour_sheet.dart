import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/shared/previews.dart';

/// "10:00 PM" or "22:00", as the phone is set up.
String formatHour(BuildContext context, int hour) =>
    formatTime(context, DateTime(2027, 1, 1, hour));

/// Lets the player pick an hour. Returns null when they close the sheet.
Future<int?> pickHour(
  BuildContext context, {
  required String title,
  required int current,
  required int unavailable,
}) => showModalBottomSheet<int>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  constraints: BoxConstraints(
    maxWidth: Sizes.maxContentWidth,
    maxHeight: MediaQuery.sizeOf(context).height * Sizes.sheetShare,
  ),
  builder: (context) =>
      _HourSheet(title: title, current: current, unavailable: unavailable),
);

class _HourSheet extends StatefulWidget {
  const _HourSheet({
    required this.title,
    required this.current,
    required this.unavailable,
  });

  final String title;
  final int current;
  final int unavailable;

  @override
  State<_HourSheet> createState() => _HourSheetState();
}

class _HourSheetState extends State<_HourSheet> {
  final GlobalKey _currentRow = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final row = _currentRow.currentContext;
      if (row != null) Scrollable.ensureVisible(row, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.x3,
            Space.x3,
            Space.x3,
            Space.x1,
          ),
          child: Semantics(
            header: true,
            child: Text(widget.title, style: AppText.heading),
          ),
        ),
        const Divider(),
        Expanded(
          child: Material(
            type: MaterialType.transparency,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // An hour of silence from 8 to 8 would be none, or all day.
                  for (var hour = 0; hour < 24; hour++)
                    if (hour != widget.unavailable)
                      ListTile(
                        key: hour == widget.current ? _currentRow : null,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: Space.x3,
                        ),
                        selected: hour == widget.current,
                        title: Text(formatHour(context, hour)),
                        trailing: hour == widget.current
                            ? const Icon(Icons.check_rounded)
                            : null,
                        onTap: () => Navigator.pop(context, hour),
                      ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
