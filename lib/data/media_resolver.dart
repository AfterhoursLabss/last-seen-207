import 'package:flutter/services.dart';
import 'package:last_seen_207/engine/story_node.dart';

/// Answers one question: is there a file for this voice note, call or photo?
///
/// The story names media by id. Files are added later, so a missing one is
/// normal, and every screen shows words instead.
class MediaResolver {
  /// Creates a resolver that knows these asset paths.
  const MediaResolver(this._assets);

  /// Reads the list of bundled files once.
  static Future<MediaResolver> load(AssetBundle bundle) async {
    final manifest = await AssetManifest.loadFromAssetBundle(bundle);
    return MediaResolver(manifest.listAssets().toSet());
  }

  final Set<String> _assets;

  /// The sound file of a voice note, or null.
  String? voice(VoiceNode node) => _find('assets/audio/${node.clip}.m4a');

  /// The picture, or null.
  String? image(ImageNode node) =>
      _find('assets/images/${node.asset}.webp') ??
      _find('assets/images/${node.asset}.png');

  /// The film or the sound of a call, or null.
  String? call(CallNode node) => node.isVideo
      ? _find('assets/video/${node.clip}.mp4')
      : _find('assets/audio/${node.clip}.m4a');

  String? _find(String path) => _assets.contains(path) ? path : null;
}
