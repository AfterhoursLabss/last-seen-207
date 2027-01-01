import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/story_node.dart';
import 'package:last_seen_207/shared/content_width.dart';

/// A photo on the whole screen. It can be zoomed with two fingers or with the
/// buttons, and the description is below it.
class PhotoScreen extends StatefulWidget {
  /// Creates the screen.
  const PhotoScreen({super.key, required this.node});

  /// The photo.
  final ImageNode node;

  @override
  State<PhotoScreen> createState() => _PhotoScreenState();
}

class _PhotoScreenState extends State<PhotoScreen> {
  static const double _maxScale = 5;
  static const double _step = 1.5;

  final TransformationController _transform = TransformationController();
  final GlobalKey _viewer = GlobalKey();
  bool _isBroken = false;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  double get _scale => _transform.value.getMaxScaleOnAxis();

  /// Zooms around the middle of the picture, and keeps it inside its frame.
  void _zoom(double factor) {
    final area = _viewer.currentContext!.size!;
    final scale = (_scale * factor).clamp(1.0, _maxScale);
    final center = area.center(Offset.zero);
    final moved = center - _transform.toScene(center) * scale;
    _transform.value = Matrix4.translationValues(
      moved.dx.clamp(area.width * (1 - scale), 0),
      moved.dy.clamp(area.height * (1 - scale), 0),
      0,
    )..multiply(Matrix4.diagonal3Values(scale, scale, 1));
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.read(context);
    final sender = scope.player.story.characters[widget.node.from]!;
    final asset = scope.media.image(widget.node);
    final title = 'Photo from ${sender.shortName}';
    if (asset == null || _isBroken) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.x3),
            child: ContentWidth(child: _Words(node: widget.node)),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          ListenableBuilder(
            listenable: _transform,
            builder: (context, _) => Row(
              children: [
                IconButton(
                  onPressed: _scale > 1.001 ? () => _zoom(1 / _step) : null,
                  tooltip: 'Zoom out',
                  icon: const Icon(Icons.zoom_out_rounded),
                ),
                IconButton(
                  onPressed: _scale < _maxScale ? () => _zoom(_step) : null,
                  tooltip: 'Zoom in',
                  icon: const Icon(Icons.zoom_in_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              key: _viewer,
              transformationController: _transform,
              maxScale: _maxScale,
              child: Center(
                child: Image.asset(
                  asset,
                  bundle: DefaultAssetBundle.of(context),
                  semanticLabel: widget.node.alt,
                  errorBuilder: (_, _, _) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) setState(() => _isBroken = true);
                    });
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.4,
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Space.x2),
                child: ContentWidth(child: _Words(node: widget.node)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// What the sender wrote, and what the picture shows.
class _Words extends StatelessWidget {
  const _Words({required this.node});

  final ImageNode node;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (node.caption != null) ...[
        Text(node.caption!, style: AppText.bodyStrong),
        const SizedBox(height: Space.x1),
      ],
      Text('In the photo', style: AppText.small),
      const SizedBox(height: Space.half),
      Text(node.alt, style: AppText.body),
    ],
  );
}
