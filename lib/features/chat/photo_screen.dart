import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/shared/content_width.dart';
import 'package:last_seen_207/shared/story_picture.dart';

/// A photo on the whole screen. It can be zoomed with two fingers or with two
/// taps.
class PhotoScreen extends StatefulWidget {
  /// Creates the screen.
  const PhotoScreen({
    super.key,
    required this.tag,
    required this.picture,
    this.caption = '',
  });

  /// Ties it to the photo it grew out of.
  final String tag;

  /// The id of the picture.
  final String picture;

  /// The caption.
  final String caption;

  @override
  State<PhotoScreen> createState() => _PhotoScreenState();
}

class _PhotoScreenState extends State<PhotoScreen> {
  final TransformationController _zoom = TransformationController();
  Offset _tapped = Offset.zero;

  static const double _closer = 2.5;

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  void _toggle() {
    final isClose = _zoom.value.getMaxScaleOnAxis() > 1.01;
    _zoom.value = isClose
        ? Matrix4.identity()
        : (Matrix4.identity()
            ..translateByDouble(
              -_tapped.dx * (_closer - 1),
              -_tapped.dy * (_closer - 1),
              0,
              1,
            )
            ..scaleByDouble(_closer, _closer, 1, 1));
  }

  @override
  Widget build(BuildContext context) {
    final services = AppScope.read(context);
    final about = services.director.story.pictures[widget.picture] ?? '';
    // Photos are always looked at in the dark.
    const colors = Palette.midnight;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: systemBars(colors),
      child: Theme(
        data: buildAppTheme(colors),
        child: Scaffold(
          backgroundColor: colors.ground,
          appBar: AppBar(
            backgroundColor: colors.ground,
            leading: IconButton(
              tooltip: 'Close',
              icon: const Icon(Icons.close_rounded),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: Semantics(
                  image: true,
                  label: about,
                  child: GestureDetector(
                    excludeFromSemantics: true,
                    onDoubleTapDown: (details) =>
                        _tapped = details.localPosition,
                    onDoubleTap: _toggle,
                    child: InteractiveViewer(
                      transformationController: _zoom,
                      maxScale: 5,
                      child: SizedBox.expand(
                        child: Hero(
                          tag: widget.tag,
                          child: StoryPicture(
                            picture: widget.picture,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.caption.isNotEmpty)
                SafeArea(
                  top: false,
                  child: ContentWidth(
                    child: Padding(
                      padding: const EdgeInsets.all(Space.x2),
                      child: Text(
                        widget.caption,
                        style: AppText.body.tint(colors.text),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
