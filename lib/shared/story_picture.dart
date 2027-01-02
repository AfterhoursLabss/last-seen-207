import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';

/// A picture of the story. When its file is missing it says what one would see.
class StoryPicture extends StatelessWidget {
  /// Creates the picture.
  const StoryPicture({
    super.key,
    required this.picture,
    this.fit = BoxFit.cover,
    this.showsWords = true,
  });

  /// Its id.
  final String picture;

  /// How it fills its box.
  final BoxFit fit;

  /// Whether a missing picture is described in words.
  final bool showsWords;

  @override
  Widget build(BuildContext context) {
    final services = AppScope.read(context);
    final asset = services.media.picture(picture)?.asset;
    final words = _Description(
      showsWords ? services.director.story.pictures[picture] ?? '' : '',
    );
    if (asset == null) return words;
    return LayoutBuilder(
      builder: (context, constraints) => Image.asset(
        asset,
        bundle: DefaultAssetBundle.of(context),
        fit: fit,
        width: constraints.maxWidth,
        height: constraints.maxHeight,
        gaplessPlayback: true,
        cacheWidth: constraints.maxWidth.isFinite
            ? (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context))
                  .ceil()
            : null,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => words,
      ),
    );
  }
}

class _Description extends StatelessWidget {
  const _Description(this.words);

  final String words;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.colors.sunken,
    child: words.isEmpty
        ? const SizedBox.expand()
        : Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Space.x2),
              child: Text(
                words,
                style: AppText.small.tint(context.colors.soft),
                textAlign: TextAlign.center,
              ),
            ),
          ),
  );
}
