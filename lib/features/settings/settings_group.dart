import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// Settings that belong together: a heading, and rows on a card.
class SettingsGroup extends StatelessWidget {
  /// Creates the group.
  const SettingsGroup({
    super.key,
    required this.title,
    this.note,
    required this.rows,
  });

  /// The heading.
  final String title;

  /// A line below the heading that explains the group.
  final String? note;

  /// The rows, usually list tiles.
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final note = this.note;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.x2,
        Space.x1,
        Space.x2,
        Space.x2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: AppText.smallStrong),
          ),
          if (note != null) ...[
            const SizedBox(height: Space.half),
            Text(note, style: AppText.small),
          ],
          if (rows.isNotEmpty) ...[
            const SizedBox(height: Space.x1),
            Material(
              color: AppColors.dusk,
              borderRadius: BorderRadius.circular(Radii.card),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (index, row) in rows.indexed) ...[
                    if (index > 0)
                      const Divider(indent: Space.x2, endIndent: Space.x2),
                    row,
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
