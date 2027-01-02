import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/story.dart';

/// A character's colour as readable text on [background].
Color characterColor(Character character, Color background) =>
    readableOn(Color(character.colorValue), background);

/// The round mark in front of a name: an initial, or a group icon.
///
/// It is decoration. The name is always next to it, so screen readers skip it.
class Avatar extends StatelessWidget {
  /// Creates an avatar for one character.
  const Avatar.character(
    Character this.character, {
    super.key,
    this.size = Sizes.avatar,
  });

  /// Creates an avatar for a group.
  const Avatar.group({super.key, this.size = Sizes.avatar}) : character = null;

  /// Creates the right avatar for a thread.
  factory Avatar.thread(ChatThread thread, Story story) => thread.isGroup
      ? const Avatar.group()
      : Avatar.character(story.characters[thread.members.first]!);

  /// The character, or null for a group.
  final Character? character;

  /// Width and height.
  final double size;

  @override
  Widget build(BuildContext context) {
    final character = this.character;
    final base = character == null
        ? AppColors.glow
        : Color(character.colorValue);
    // A muted disc. At full strength several of them would outshine the one
    // thing on the screen that matters.
    final disc = Color.lerp(AppColors.ink, base, 0.28)!;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: disc, shape: BoxShape.circle),
        child: character == null
            ? Icon(
                Icons.people_alt_rounded,
                size: size / 2,
                color: readableOn(base, disc),
              )
            : Text(
                character.shortName.characters.first,
                textScaler: TextScaler.noScaling,
                style: AppText.heading.copyWith(
                  fontSize: size / 2,
                  height: 1,
                  color: readableOn(base, disc),
                ),
              ),
      ),
    );
  }
}
