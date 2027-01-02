import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:last_seen_207/app/story_player.dart';
import 'package:last_seen_207/data/app_settings.dart';
import 'package:last_seen_207/data/notification_service.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/engine/story_node.dart';

/// Decides which notification is planned, from the story and the settings.
///
/// The story may be closed at any moment, so the plan is always made as soon as
/// a wait begins, and taken back as soon as it is over.
class NotificationCenter extends ChangeNotifier {
  /// Creates the center. Call [start] before anything else.
  NotificationCenter({
    required this._player,
    required this._settings,
    required this._service,
  });

  final StoryPlayer _player;
  final SettingsController _settings;
  final NotificationService _service;

  bool _isAllowed = false;
  bool _isReady = false;
  bool _isDisposed = false;
  PlannedNotification? _planned;
  Future<void> _work = Future.value();

  /// Whether the phone lets this app show notifications.
  bool get isAllowed => _isAllowed;

  /// Whether the player gets notifications: they want them, and the phone lets
  /// them through.
  bool get isOn => _isAllowed && _settings.value.notifications;

  /// Whether to offer notifications now. Only once, and only to players who
  /// would not get them otherwise.
  bool get shouldOffer =>
      _isReady && !_isAllowed && !_settings.value.hasAnsweredPrompt;

  /// Gets ready. Returns the thread of the notification that started the app.
  Future<String?> start({required ValueChanged<String> onOpened}) async {
    final String? threadId;
    try {
      threadId = await _service.start(onOpened: onOpened);
      _isAllowed = await _service.isAllowed();
    } on Object catch (error) {
      // The story plays without notifications too.
      debugPrint('notifications do not work: $error');
      return null;
    }
    if (_isDisposed) return null;
    _isReady = true;
    _player.addListener(_sync);
    _settings.addListener(_sync);
    // Something may be planned from before the app was closed.
    _planned = _wanted();
    _send(_planned);
    notifyListeners();
    return threadId;
  }

  /// Looks at the phone's settings again. Called when the app comes back.
  Future<void> refresh() async {
    if (!_isReady) return;
    _setAllowed(await _service.isAllowed());
  }

  /// Turns notifications on, and asks for permission when it is needed.
  /// Returns whether they will arrive.
  Future<bool> turnOn() async {
    _settings.change(_settings.value.copyWith(notifications: true));
    if (!_isReady) return false;
    if (!_isAllowed) _setAllowed(await _service.askPermission());
    _settings.change(_settings.value.copyWith(hasAnsweredPrompt: true));
    return isOn;
  }

  /// Turns notifications off.
  void turnOff() =>
      _settings.change(_settings.value.copyWith(notifications: false));

  /// The player does not want to be asked.
  void declineOffer() =>
      _settings.change(_settings.value.copyWith(hasAnsweredPrompt: true));

  /// Opens this app's page in the phone's settings.
  Future<void> openPhoneSettings() => _service.openPhoneSettings();

  @override
  void dispose() {
    _isDisposed = true;
    _player.removeListener(_sync);
    _settings.removeListener(_sync);
    super.dispose();
  }

  void _setAllowed(bool isAllowed) {
    if (_isDisposed || _isAllowed == isAllowed) return;
    _isAllowed = isAllowed;
    _sync();
    notifyListeners();
  }

  void _sync() {
    final wanted = _wanted();
    if (wanted == _planned) return;
    _planned = wanted;
    _send(wanted);
  }

  /// One after the other, so that the last one wins.
  void _send(PlannedNotification? notification) {
    _work = _work
        .then(
          (_) => notification == null
              ? _service.cancel()
              : _service.plan(notification),
        )
        .catchError((Object error) {
          debugPrint('notification: $error');
        });
  }

  PlannedNotification? _wanted() {
    if (!isOn || !_player.hasBegun) return null;
    final wait = _player.status;
    if (wait is! Waiting) return null;
    final text = wait.node.notification;
    if (text == null) return null;
    final settings = _settings.value;
    final mayWriteAtNight = settings.nightCharacters.contains(_writer(wait));
    return PlannedNotification(
      threadId: wait.threadId,
      title: _player.story.threads[wait.threadId]!.title,
      text: text,
      at: mayWriteAtNight ? wait.until : settings.quietHours.delay(wait.until),
    );
  }

  /// Who writes when the wait is over: the sender of the next line, or the
  /// other person in the chat.
  String? _writer(Waiting wait) {
    final episode = _player.story.episode(_player.state.current!.episodeId)!;
    final next = episode.nodes[wait.node.next];
    if (next is SpokenNode) return next.from;
    final members = _player.story.threads[wait.threadId]!.members;
    return members.length == 1 ? members.single : null;
  }
}
