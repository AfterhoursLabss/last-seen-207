import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// A new screen comes in from the right, as in other chat apps, and only fades
/// when the phone asks apps to keep still.
class SlidePageTransitionsBuilder extends PageTransitionsBuilder {
  /// Creates the builder.
  const SlidePageTransitionsBuilder();

  @override
  Duration get transitionDuration => Motion.medium;

  @override
  Duration get reverseTransitionDuration => Motion.medium;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (Motion.isReduced(context)) return child;
    final curve = CurvedAnimation(
      parent: animation,
      curve: Motion.curve,
      reverseCurve: Motion.curve.flipped,
    );
    final fade = FadeTransition(opacity: curve, child: child);
    if (route.fullscreenDialog) return fade;
    return SlideTransition(
      position: Tween(
        begin: const Offset(0.2, 0),
        end: Offset.zero,
      ).animate(curve),
      child: fade,
    );
  }
}

/// A screen that lies on top of everything, like a call. It fades in.
class StageRoute extends PageRoute<void> {
  /// Creates the route.
  StageRoute(this.builder);

  /// Builds the screen.
  final WidgetBuilder builder;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => Motion.medium;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => builder(context);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => Motion.isReduced(context)
      ? child
      : FadeTransition(opacity: animation, child: child);
}
