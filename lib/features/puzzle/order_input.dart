import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/puzzle.dart';

/// A list the player puts in order, by dragging or with the arrows.
class OrderInput extends StatelessWidget {
  /// Creates the input.
  const OrderInput({
    super.key,
    required this.puzzle,
    required this.itemIds,
    required this.onChanged,
  });

  /// The puzzle.
  final OrderPuzzle puzzle;

  /// The item ids, first to last.
  final List<String> itemIds;

  /// Called with the new order.
  final ValueChanged<List<String>> onChanged;

  void _move(int from, int to) {
    final ids = [...itemIds];
    ids.insert(to, ids.removeAt(from));
    onChanged(ids);
  }

  @override
  Widget build(BuildContext context) {
    final texts = {for (final item in puzzle.items) item.id: item.text};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'First one on top. Hold and drag, or use the arrows.',
          style: AppText.small,
        ),
        const SizedBox(height: Space.x1),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          proxyDecorator: (child, _, _) =>
              Material(type: MaterialType.transparency, child: child),
          itemCount: itemIds.length,
          onReorderItem: _move,
          itemBuilder: (context, index) => ReorderableDelayedDragStartListener(
            key: ValueKey(itemIds[index]),
            index: index,
            child: _Item(
              number: index + 1,
              text: texts[itemIds[index]]!,
              onUp: index == 0 ? null : () => _move(index, index - 1),
              onDown: index == itemIds.length - 1
                  ? null
                  : () => _move(index, index + 1),
            ),
          ),
        ),
      ],
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.number,
    required this.text,
    required this.onUp,
    required this.onDown,
  });

  final int number;
  final String text;
  final VoidCallback? onUp;
  final VoidCallback? onDown;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.x1),
    child: Container(
      padding: const EdgeInsets.only(left: Space.x2),
      decoration: BoxDecoration(
        color: AppColors.dusk,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Text('$number', style: AppText.smallStrong),
          const SizedBox(width: Space.x2),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.x1),
              child: Text(text, style: AppText.body),
            ),
          ),
          Column(
            children: [
              IconButton(
                onPressed: onUp,
                tooltip: 'Move up: $text',
                icon: const Icon(Icons.keyboard_arrow_up_rounded),
              ),
              IconButton(
                onPressed: onDown,
                tooltip: 'Move down: $text',
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
