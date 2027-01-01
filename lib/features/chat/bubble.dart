import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// A speech bubble. Received ones are on the left, the player's on the right.
class Bubble extends StatelessWidget {
  /// Creates a bubble around [child].
  const Bubble({
    super.key,
    required this.isPlayer,
    required this.child,
    this.startsRun = true,
    this.sender,
    this.senderColor = AppColors.glowText,
    this.padding = textPadding,
  });

  /// Space around text.
  static const EdgeInsets textPadding = EdgeInsets.symmetric(
    horizontal: Space.x2,
    vertical: Space.x1,
  );

  /// Whether the player wrote it.
  final bool isPlayer;

  /// Whether it is the first of several from the same person.
  final bool startsRun;

  /// The name above it, in group chats.
  final String? sender;

  /// The colour of [sender].
  final Color senderColor;

  /// Space around the content.
  final EdgeInsets padding;

  /// The content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const round = Radius.circular(Radii.card);
    const tail = Radius.circular(Radii.tail);
    final bubble = DecoratedBox(
      decoration: BoxDecoration(
        color: isPlayer ? AppColors.liquid : AppColors.dusk,
        borderRadius: BorderRadius.only(
          topLeft: !isPlayer && startsRun ? tail : round,
          topRight: isPlayer && startsRun ? tail : round,
          bottomLeft: round,
          bottomRight: round,
        ),
      ),
      child: Padding(padding: padding, child: child),
    );
    return Padding(
      padding: EdgeInsets.only(top: startsRun ? Space.x2 : Space.half),
      child: LayoutBuilder(
        builder: (context, constraints) => Align(
          alignment: isPlayer ? Alignment.centerRight : Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: constraints.maxWidth * Sizes.bubbleShare,
            ),
            child: sender == null || !startsRun
                ? bubble
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(
                          left: Space.half,
                          bottom: Space.half,
                        ),
                        child: Text(
                          sender!,
                          style: AppText.smallStrong.copyWith(
                            color: senderColor,
                          ),
                        ),
                      ),
                      bubble,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// A centred line that nobody said, such as a time.
class SystemLine extends StatelessWidget {
  /// Creates the line.
  const SystemLine(this.text, {super.key});

  /// What it says.
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      top: Space.x2,
      left: Space.x2,
      right: Space.x2,
    ),
    child: Text(text, style: AppText.small, textAlign: TextAlign.center),
  );
}

/// A centred line with an icon, for something the player did or found.
class NoteLine extends StatelessWidget {
  /// Creates the line.
  const NoteLine({
    super.key,
    required this.icon,
    required this.text,
    this.onTap,
  });

  /// What kind of thing it is.
  final IconData icon;

  /// What happened.
  final String text;

  /// Opens the details, if there are any.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final line = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.x2,
        vertical: Space.x1,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: Sizes.iconSmall, color: AppColors.glowText),
          const SizedBox(width: Space.x1),
          Flexible(child: Text(text, style: AppText.smallStrong)),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: Space.x1),
      child: Center(
        child: onTap == null
            ? line
            : Semantics(
                button: true,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(Radii.large),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: Sizes.tapTarget,
                    ),
                    child: Center(widthFactor: 1, heightFactor: 1, child: line),
                  ),
                ),
              ),
      ),
    );
  }
}

/// The heading where an episode starts.
class EpisodeHeading extends StatelessWidget {
  /// Creates the heading.
  const EpisodeHeading({super.key, required this.number, required this.title});

  /// The episode's number.
  final int number;

  /// The episode's title.
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.x3, bottom: Space.x1),
    child: Semantics(
      header: true,
      child: Column(
        children: [
          Text('Episode $number', style: AppText.small),
          Text(title, style: AppText.heading, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}
