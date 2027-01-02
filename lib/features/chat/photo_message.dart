import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/features/chat/bubble.dart';
import 'package:last_seen_207/features/chat/photo_screen.dart';
import 'package:last_seen_207/features/premium/premium_screen.dart';
import 'package:last_seen_207/shared/story_picture.dart';

/// A photo in a bubble, with its caption. One that is only for premium players
/// is blurred until they have the pass.
class PhotoMessage extends StatelessWidget {
  /// Creates the photo.
  const PhotoMessage({
    super.key,
    required this.id,
    required this.picture,
    required this.caption,
    required this.time,
    required this.isLocked,
  });

  /// The id of the message, so that the photo can grow into its own screen.
  final String id;

  /// The id of the picture.
  final String picture;

  /// The caption. It can be empty.
  final String caption;

  /// The time in the corner.
  final MessageTime time;

  /// Whether only premium players can see it.
  final bool isLocked;

  @override
  Widget build(BuildContext context) {
    final services = AppScope.read(context);
    final colors = context.colors;
    final media = services.media.picture(picture);
    final about = services.director.story.pictures[picture] ?? caption;
    final ratio = (media?.aspectRatio ?? 4 / 3).clamp(0.7, 2.0);
    final image = AspectRatio(
      aspectRatio: ratio,
      child: isLocked
          ? _Locked(picture: picture)
          : Hero(
              tag: id,
              child: StoryPicture(picture: picture),
            ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          label: isLocked ? 'Premium photo. See what premium is.' : about,
          excludeSemantics: true,
          child: Material(
            type: MaterialType.transparency,
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.picture),
                  child: image,
                ),
                Positioned.fill(
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(Radii.picture),
                      onTap: () => services.navigator.open(
                        isLocked
                            ? const PremiumScreen()
                            : PhotoScreen(
                                tag: id,
                                picture: picture,
                                caption: caption,
                              ),
                      ),
                    ),
                  ),
                ),
                if (caption.isEmpty)
                  Positioned(
                    right: Space.x1,
                    bottom: Space.x1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.scrim,
                        borderRadius: BorderRadius.circular(Radii.small),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.x1,
                          vertical: Space.half / 2,
                        ),
                        child: MessageTime(
                          time: time.time,
                          ticks: time.ticks,
                          color: colors.onMine,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (caption.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.x1,
              Space.half,
              Space.x1,
              Space.half,
            ),
            child: TextWithTime(text: caption, time: time),
          ),
      ],
    );
  }
}

/// The photo behind frosted glass.
class _Locked extends StatelessWidget {
  const _Locked({required this.picture});

  final String picture;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ui.ImageFilter.blur(
            sigmaX: Space.x3,
            sigmaY: Space.x3,
            tileMode: TileMode.clamp,
          ),
          child: StoryPicture(picture: picture, showsWords: false),
        ),
        ColoredBox(color: colors.scrim),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_rounded,
                size: Sizes.icon,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: Space.half),
              Text(
                'Premium photo',
                style: AppText.smallStrong.tint(colors.onMine),
                textAlign: TextAlign.center,
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.5),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
