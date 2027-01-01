import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// Changes its height smoothly when [child] changes, or at once when the phone
/// asks apps to keep still.
class SmoothSize extends StatelessWidget {
  /// Creates the widget.
  const SmoothSize({super.key, required this.child});

  /// The content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // AnimatedSize does not work with a duration of zero.
    if (Motion.isReduced(context)) return child;
    return AnimatedSize(
      duration: Motion.medium,
      curve: Motion.curve,
      alignment: Alignment.topCenter,
      child: child,
    );
  }
}
