import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/transcript.dart';

/// A round picture of somebody, or the first letter of the name.
class Avatar extends StatelessWidget {
  /// Creates an avatar that shows the picture [picture].
  const Avatar({
    super.key,
    required this.name,
    required this.picture,
    this.tone = 0,
    this.size = Sizes.avatar,
  });

  /// The avatar of [person].
  factory Avatar.person(
    BuildContext context,
    String person, {
    Key? key,
    double size = Sizes.avatar,
  }) {
    final director = AppScope.read(context).director;
    final story = director.story;
    final info = story.people[person]!;
    String fill(String text) => story.words.fill(text, director.state);
    final picture = info.picture;
    return Avatar(
      key: key,
      name: fill(info.name),
      picture: picture == null ? null : fill(picture).toLowerCase(),
      tone: info.tone,
      size: size,
    );
  }

  /// The avatar of a chat: the person in it, the picture of a group, or a shape
  /// for a number that nobody knows.
  factory Avatar.chat(
    BuildContext context,
    String chat,
    ChatLog log, {
    Key? key,
    double size = Sizes.avatar,
  }) {
    final face = log.face;
    if (face != null) {
      return Avatar.person(context, face, key: key, size: size);
    }
    final info = AppScope.read(context).director.story.chats[chat]!;
    return Avatar(
      key: key,
      name: info.isGroup ? log.title : '',
      picture: info.picture,
      size: size,
    );
  }

  /// Whose avatar it is. Empty when nobody knows.
  final String name;

  /// The id of the picture.
  final String? picture;

  /// The colour behind the letter.
  final int tone;

  /// Width and height.
  final double size;

  @override
  Widget build(BuildContext context) {
    final asset = AppScope.read(context).media.picture(picture)?.asset;
    final colors = context.colors;
    final color = colors.person(tone);
    final letter = Container(
      color: Color.alphaBlend(color.withValues(alpha: 0.22), colors.surface),
      alignment: Alignment.center,
      child: name.isEmpty
          ? Icon(Icons.person_rounded, size: size * 0.6, color: color)
          : Text(
              name.characters.first.toUpperCase(),
              textScaler: TextScaler.noScaling,
              style: AppText.heading.copyWith(
                color: color,
                fontSize: size * 0.44,
                height: 1,
              ),
            ),
    );
    return ExcludeSemantics(
      child: ClipOval(
        child: SizedBox.square(
          dimension: size,
          child: asset == null
              ? letter
              : Image.asset(
                  asset,
                  bundle: DefaultAssetBundle.of(context),
                  fit: BoxFit.cover,
                  cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                      .ceil(),
                  errorBuilder: (_, _, _) => letter,
                ),
        ),
      ),
    );
  }
}
