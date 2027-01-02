import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/shared/scroll_area.dart';

/// The area at the bottom of a screen where the player acts.
///
/// It stays above the gesture bar and the keyboard, and it scrolls when large
/// text makes it taller than its share of the screen.
class BottomPanel extends StatelessWidget {
  /// Creates the panel.
  const BottomPanel({super.key, required this.child});

  /// The controls.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context).height;
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(maxHeight: screen * Sizes.replyShare),
      decoration: const BoxDecoration(
        color: AppColors.dusk,
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.large)),
      ),
      child: SafeArea(
        top: false,
        child: ScrollArea(
          padding: const EdgeInsets.all(Space.x2),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: Sizes.maxContentWidth,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
