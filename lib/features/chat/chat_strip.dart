import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// A bar that leads to another chat where something is going on.
class ChatStrip extends StatelessWidget {
  /// Creates the bar.
  const ChatStrip({
    super.key,
    required this.title,
    required this.text,
    required this.onTap,
  });

  /// The other chat.
  final String title;

  /// What is going on there.
  final String text;

  /// Goes there.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    liveRegion: true,
    child: Material(
      color: AppColors.dusk,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Sizes.button),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.x2,
              vertical: Space.x1,
            ),
            child: Row(
              children: [
                const _MoonDot(),
                const SizedBox(width: Space.x2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppText.bodyStrong),
                      Text(
                        text,
                        style: AppText.small,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.x1),
                const Icon(Icons.chevron_right_rounded, color: AppColors.mist),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _MoonDot extends StatelessWidget {
  const _MoonDot();

  @override
  Widget build(BuildContext context) => Container(
    width: Sizes.dot,
    height: Sizes.dot,
    decoration: const BoxDecoration(
      color: AppColors.moon,
      shape: BoxShape.circle,
    ),
  );
}
