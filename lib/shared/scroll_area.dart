import 'package:flutter/material.dart';

/// Scrolls [child] when it does not fit, and then shows a scrollbar, so that
/// nobody misses what is below.
class ScrollArea extends StatefulWidget {
  /// Creates the area.
  const ScrollArea({
    super.key,
    this.padding = EdgeInsets.zero,
    required this.child,
  });

  /// Space around the content. It scrolls too.
  final EdgeInsets padding;

  /// The content.
  final Widget child;

  @override
  State<ScrollArea> createState() => _ScrollAreaState();
}

class _ScrollAreaState extends State<ScrollArea> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scrollbar(
    controller: _controller,
    thumbVisibility: true,
    child: SingleChildScrollView(
      controller: _controller,
      padding: widget.padding,
      child: widget.child,
    ),
  );
}
