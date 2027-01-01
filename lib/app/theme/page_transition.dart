import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// A short fade between screens, or none when the phone asks apps to keep
/// still.
class FadePageTransitionsBuilder extends PageTransitionsBuilder {
  /// Creates the builder.
  const FadePageTransitionsBuilder();

  @override
  Duration get transitionDuration => Motion.medium;

  @override
  Duration get reverseTransitionDuration => Motion.short;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (Motion.isReduced(context)) return child;
    return FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Motion.curve),
      child: child,
    );
  }
}
