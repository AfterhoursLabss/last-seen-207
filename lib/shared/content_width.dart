import 'package:flutter/widgets.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// Keeps its child from growing too wide on a big screen.
class ContentWidth extends StatelessWidget {
  /// Creates the box.
  const ContentWidth({super.key, required this.child});

  /// What is inside.
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: Sizes.maxContentWidth),
      child: child,
    ),
  );
}
