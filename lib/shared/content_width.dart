import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// Keeps content readable on wide screens.
class ContentWidth extends StatelessWidget {
  /// Creates the limit around [child].
  const ContentWidth({super.key, required this.child});

  /// The content.
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: Sizes.maxContentWidth),
      child: child,
    ),
  );
}
