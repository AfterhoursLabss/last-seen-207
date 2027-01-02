import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// A sheet of paper in a message: a letter, a table, or a page of a log.
class DocMessage extends StatelessWidget {
  /// Creates the sheet.
  const DocMessage({super.key, required this.title, required this.rows});

  /// What it is.
  final String title;

  /// The lines, each with one or more cells.
  final List<List<String>> rows;

  /// Cells up to this length stand next to each other.
  static const int _shortCell = 12;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(Radii.picture),
      ),
      padding: const EdgeInsets.all(Space.x1 + Space.half),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: colors.onCard),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.description_outlined,
                  size: Sizes.iconSmall,
                  color: colors.onCardSoft,
                ),
                const SizedBox(width: Space.x1),
                Expanded(
                  child: Text(
                    title,
                    style: AppText.smallStrong.tint(colors.onCard),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.x1),
            if (_isTable)
              _Table(rows)
            else if (rows.isNotEmpty && rows.first.length == 1)
              _Letter(rows)
            else
              for (final (index, row) in rows.indexed) ...[
                if (index > 0) const _Rule(),
                _Line(row),
              ],
          ],
        ),
      ),
    );
  }

  /// Short cells, and the same number in every row.
  bool get _isTable =>
      rows.length > 1 &&
      rows.first.length > 1 &&
      rows.every(
        (row) =>
            row.length == rows.first.length &&
            row.every((cell) => cell.length <= _shortCell),
      );
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) => Container(
    height: Sizes.hairline,
    margin: const EdgeInsets.symmetric(vertical: Space.half),
    color: context.colors.onCardSoft.withValues(alpha: 0.25),
  );
}

class _Table extends StatelessWidget {
  const _Table(this.rows);

  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) {
    final line = BorderSide(
      color: context.colors.onCardSoft.withValues(alpha: 0.25),
    );
    return Table(
      border: TableBorder(
        horizontalInside: line,
        verticalInside: rows.first.length > 2 ? line : BorderSide.none,
      ),
      children: [
        for (final row in rows)
          TableRow(
            children: [
              for (final cell in row)
                Padding(
                  padding: const EdgeInsets.all(Space.half),
                  child: Text(
                    cell,
                    style: AppText.small.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

/// Written by hand, line by line.
class _Letter extends StatelessWidget {
  const _Letter(this.rows);

  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final row in rows) Text(row.join('   '), style: AppText.hand),
    ],
  );
}

/// The first cell says what the others are about.
class _Line extends StatelessWidget {
  const _Line(this.cells);

  final List<String> cells;

  @override
  Widget build(BuildContext context) {
    final rest = cells.skip(1).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          cells.first,
          style: AppText.tinyStrong.tint(context.colors.onCardSoft),
        ),
        if (rest.isNotEmpty)
          Wrap(
            spacing: Space.x2,
            children: [
              for (final cell in rest)
                Text(
                  cell,
                  style: AppText.small.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
