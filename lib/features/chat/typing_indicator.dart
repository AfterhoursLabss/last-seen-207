import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/story_node.dart';

/// What someone is doing, as words: "typing", "recording a voice note".
String activityOf(SpokenNode node) => switch (node) {
  VoiceNode() => 'recording a voice note',
  ImageNode() => 'sending a photo',
  _ => 'typing',
};

/// A received bubble with three dots that breathe.
class TypingIndicator extends StatefulWidget {
  /// Creates the indicator.
  const TypingIndicator({super.key, required this.node, required this.name});

  /// What is about to arrive.
  final SpokenNode node;

  /// Who is sending it.
  final String name;

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _beat = AnimationController(
    vsync: this,
    duration: Motion.beat,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.isReduced(context)) {
      _beat.stop();
    } else if (!_beat.isAnimating) {
      _beat.repeat();
    }
  }

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${widget.name} is ${activityOf(widget.node)}',
    excludeSemantics: true,
    child: Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(top: Space.x1),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.x2,
          vertical: Space.x1,
        ),
        decoration: BoxDecoration(
          color: AppColors.dusk,
          borderRadius: BorderRadius.circular(Radii.card),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.node is VoiceNode) const _KindIcon(Icons.mic_rounded),
            if (widget.node is ImageNode) const _KindIcon(Icons.image_rounded),
            AnimatedBuilder(
              animation: _beat,
              builder: (context, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 3; i++)
                    Opacity(opacity: _opacityOf(i), child: const _Dot()),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  double _opacityOf(int dot) {
    if (!_beat.isAnimating) return 1;
    final wave = math.sin((_beat.value - dot * 0.16) * 2 * math.pi);
    return 0.65 + 0.35 * wave;
  }
}

class _KindIcon extends StatelessWidget {
  const _KindIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: Space.x1),
    child: Icon(icon, size: Sizes.iconSmall, color: AppColors.glowText),
  );
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) => Container(
    width: Sizes.dot,
    height: Sizes.dot,
    margin: const EdgeInsets.symmetric(
      horizontal: Space.half / 2,
      vertical: Space.x1,
    ),
    decoration: const BoxDecoration(
      color: AppColors.glowText,
      shape: BoxShape.circle,
    ),
  );
}
