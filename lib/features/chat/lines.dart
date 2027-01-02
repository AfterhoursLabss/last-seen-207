import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/shared/dates.dart';

/// A day begins.
class DayLine extends StatelessWidget {
  /// Creates the line.
  const DayLine({super.key, required this.day});

  /// The day.
  final DateTime day;

  @override
  Widget build(BuildContext context) => _Chip(
    child: Text(
      formatDay(day),
      style: AppText.tinyStrong.tint(context.colors.soft),
      textAlign: TextAlign.center,
    ),
  );
}

/// Here begins what the player has not read.
class UnreadLine extends StatelessWidget {
  /// Creates the line.
  const UnreadLine({super.key, required this.count});

  /// How many messages come after it.
  final int count;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: Space.x1),
    padding: const EdgeInsets.symmetric(vertical: Space.half),
    color: context.colors.quiet,
    child: Text(
      count == 1 ? '1 new message' : '$count new messages',
      style: AppText.tinyStrong.tint(context.colors.onQuiet),
      textAlign: TextAlign.center,
    ),
  );
}

/// A line that nobody sent: what the player does, sees or thinks.
class NoteLine extends StatelessWidget {
  /// Creates the line.
  const NoteLine({super.key, required this.text});

  /// The words.
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: Space.x2,
      vertical: Space.x1,
    ),
    child: Center(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.wall,
          borderRadius: BorderRadius.circular(Radii.small),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.x1),
          child: Text(
            text,
            style: AppText.small.tint(context.colors.soft),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
  );
}

/// Something that happened in the game: a clue, a solved puzzle.
class EventLine extends StatelessWidget {
  /// Creates the line.
  const EventLine({
    super.key,
    required this.icon,
    required this.text,
    this.onTap,
  });

  /// A picture of it.
  final IconData icon;

  /// The words.
  final String text;

  /// Leads to it.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _Chip(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: Sizes.iconSmall, color: colors.accent),
          const SizedBox(width: Space.x1),
          Flexible(
            child: Text(
              text,
              style: AppText.smallStrong.tint(
                onTap == null ? colors.soft : colors.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The three minutes begin or end.
class WindowLine extends StatelessWidget {
  /// Creates the line.
  const WindowLine({super.key, required this.time, required this.isOpening});

  /// When it happened.
  final DateTime time;

  /// Whether they begin.
  final bool isOpening;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final line = Expanded(
      child: Container(height: Sizes.hairline, color: colors.line),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.x2,
        vertical: Space.x2,
      ),
      child: Row(
        children: [
          line,
          const SizedBox(width: Space.x1),
          DecoratedBox(
            decoration: BoxDecoration(color: colors.wall),
            child: Text(
              formatTime(context, time),
              style: AppText.smallStrong.tint(
                isOpening ? colors.moonText : colors.soft,
              ),
            ),
          ),
          const SizedBox(width: Space.x1),
          line,
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(
      horizontal: Space.x2,
      vertical: onTap == null ? Space.x1 : 0,
    ),
    child: Center(
      child: Material(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(Radii.large),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: onTap == null ? 0 : Sizes.tapTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.x2,
                vertical: Space.half,
              ),
              child: Center(widthFactor: 1, heightFactor: 1, child: child),
            ),
          ),
        ),
      ),
    ),
  );
}
