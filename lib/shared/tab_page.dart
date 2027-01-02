import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/shared/content_width.dart';

/// A page behind one of the bottom tabs: a large title and the content.
class TabPage extends StatelessWidget {
  /// Creates the page.
  const TabPage({
    super.key,
    required this.title,
    this.trailing,
    required this.child,
  });

  /// The title.
  final String title;

  /// Something at the end of the title line.
  final Widget? trailing;

  /// The content. It scrolls on its own.
  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: ContentWidth(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.x2,
              Space.x1,
              Space.x1,
              Space.x1,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(title, style: AppText.title),
                    ),
                  ),
                  ?trailing,
                ],
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    ),
  );
}
