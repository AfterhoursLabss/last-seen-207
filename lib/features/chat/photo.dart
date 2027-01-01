import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/story_node.dart';
import 'package:last_seen_207/features/chat/photo_screen.dart';

/// The inside of a photo's bubble: the picture, or a card that describes it.
class Photo extends StatelessWidget {
  /// Creates the photo.
  const Photo({super.key, required this.node});

  /// The story node.
  final ImageNode node;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.read(context);
    final asset = scope.media.image(node);
    final caption = node.caption;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          onTapHint: 'open the photo',
          child: Material(
            color: AppColors.ink,
            borderRadius: BorderRadius.circular(Radii.small),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => scope.navigator.open(PhotoScreen(node: node)),
              child: asset == null
                  ? PhotoDescription(node: node)
                  : AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Image.asset(
                        asset,
                        bundle: DefaultAssetBundle.of(context),
                        fit: BoxFit.cover,
                        semanticLabel: node.alt,
                        errorBuilder: (_, _, _) => SingleChildScrollView(
                          child: PhotoDescription(node: node),
                        ),
                      ),
                    ),
            ),
          ),
        ),
        if (caption != null)
          Padding(
            padding: const EdgeInsets.only(
              left: Space.x1,
              right: Space.x1,
              top: Space.x1,
            ),
            child: Text(caption, style: AppText.body),
          ),
      ],
    );
  }
}

/// Stands in for a picture that is missing.
class PhotoDescription extends StatelessWidget {
  /// Creates the description.
  const PhotoDescription({super.key, required this.node});

  /// The photo.
  final ImageNode node;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(Space.x2),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.image_outlined,
              size: Sizes.iconSmall,
              color: AppColors.glowText,
            ),
            const SizedBox(width: Space.half),
            Flexible(child: Text('Photo', style: AppText.smallStrong)),
          ],
        ),
        const SizedBox(height: Space.half),
        Text(node.alt, style: AppText.body.copyWith(color: AppColors.mist)),
      ],
    ),
  );
}
