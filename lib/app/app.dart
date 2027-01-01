import 'dart:async';

import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_navigator.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/load_error_screen.dart';
import 'package:last_seen_207/app/notification_center.dart';
import 'package:last_seen_207/app/story_player.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/data/app_settings.dart';
import 'package:last_seen_207/data/clip_player.dart';
import 'package:last_seen_207/data/key_value_store.dart';
import 'package:last_seen_207/data/media_resolver.dart';
import 'package:last_seen_207/data/notification_service.dart';
import 'package:last_seen_207/data/save_game.dart';
import 'package:last_seen_207/data/save_store.dart';
import 'package:last_seen_207/data/story_loader.dart';
import 'package:last_seen_207/engine/clock.dart';
import 'package:last_seen_207/engine/json_reader.dart';
import 'package:last_seen_207/engine/story.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/features/call/call_screen.dart';
import 'package:last_seen_207/features/home/home_screen.dart';
import 'package:last_seen_207/features/intro/intro_screen.dart';

/// What the app needs from outside. Tests pass their own.
final class AppDependencies {
  /// Creates the dependencies.
  const AppDependencies({
    required this.bundle,
    required this.store,
    required this.notifications,
    this.clock = const SystemClock(),
    this.rules = const GameRules(),
    this.makeClipPlayer = AssetClipPlayer.new,
  });

  /// Where the story and the media are read from.
  final AssetBundle bundle;

  /// Where the save is kept.
  final KeyValueStore store;

  /// Shows notifications on the phone.
  final NotificationService notifications;

  /// Where the time comes from.
  final Clock clock;

  /// Prices and starting values.
  final GameRules rules;

  /// Plays sound and film.
  final ClipPlayerFactory makeClipPlayer;
}

/// The whole app. It loads the story and the save, and then plays.
class LastSeenApp extends StatefulWidget {
  /// Creates the app.
  const LastSeenApp({super.key, required this.dependencies});

  /// What the app needs from outside.
  final AppDependencies dependencies;

  @override
  State<LastSeenApp> createState() => _LastSeenAppState();
}

class _LastSeenAppState extends State<LastSeenApp> {
  final AppNavigator _navigator = AppNavigator();
  late final AppLifecycleListener _lifecycle;
  late final SaveStore _saves = SaveStore(widget.dependencies.store);

  late final ClipDeck _clips = ClipDeck(widget.dependencies.makeClipPlayer);
  late final SettingsController _settings = SettingsController(
    widget.dependencies.store,
  );

  AppServices? _services;
  bool _isInCall = false;
  LoadError? _error;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
    unawaited(_load());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _services?.notifications.dispose();
    _services?.player.dispose();
    _settings.dispose();
    _navigator.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    final Story story;
    final MediaResolver media;
    try {
      story = await StoryLoader(widget.dependencies.bundle).load();
      media = await MediaResolver.load(widget.dependencies.bundle);
    } on Object catch (error) {
      _fail(LoadError.story, error);
      return;
    }
    final engine = StoryEngine(
      story: story,
      clock: widget.dependencies.clock,
      rules: widget.dependencies.rules,
    );
    final SaveGame? save;
    try {
      save = await _saves.load();
      if (save != null && !engine.canPlay(save.state)) {
        throw const DataFormatException('the save does not fit the story');
      }
      await _settings.load();
    } on Object catch (error) {
      _fail(LoadError.save, error);
      return;
    }
    if (!mounted) return;
    final player = StoryPlayer(engine: engine, saves: _saves, save: save)
      ..addListener(_openCall);
    final notifications = NotificationCenter(
      player: player,
      settings: _settings,
      service: widget.dependencies.notifications,
    );
    setState(
      () => _services = AppServices(
        player: player,
        settings: _settings,
        notifications: notifications,
        navigator: _navigator,
        media: media,
        clips: _clips,
      ),
    );
    final state = WidgetsBinding.instance.lifecycleState;
    if (state == null || state == AppLifecycleState.resumed) player.resume();
    final opened = await notifications.start(onOpened: _openThread);
    if (opened != null) _openThread(opened);
  }

  /// Opens the chat of a notification that was tapped.
  void _openThread(String threadId) {
    final player = _services?.player;
    if (player == null || _isInCall) return;
    if (player.entriesOf(threadId).isEmpty) return;
    if (player.isOpen(threadId)) {
      _navigator.backToThread(threadId);
    } else {
      _navigator.openThread(threadId);
    }
  }

  /// The log says what is wrong, for whoever writes the story.
  void _fail(LoadError error, Object reason) {
    debugPrint('could not load the ${error.name}: $reason');
    if (mounted) setState(() => _error = error);
  }

  Future<void> _startOver() async {
    await _saves.clear();
    await _load();
  }

  /// Puts a call on top of whatever is on screen.
  void _openCall() {
    final player = _services?.player;
    final call = player?.call;
    if (player == null || call == null || _isInCall) return;
    _isInCall = true;
    final isReturned = player.isCallReturned;
    unawaited(
      _navigator.key.currentState
          ?.push(
            MaterialPageRoute<void>(
              fullscreenDialog: true,
              builder: (context) =>
                  CallScreen(node: call, isReturned: isReturned),
            ),
          )
          .whenComplete(() => _isInCall = false),
    );
  }

  void _onLifecycle(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _services?.player.resume();
        unawaited(_services?.notifications.refresh());
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _services?.player.pause();
      case AppLifecycleState.inactive:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = _services;
    final error = _error;
    return MaterialApp(
      title: 'Last Seen 2:07',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      navigatorKey: _navigator.key,
      builder: (context, child) => AnnotatedRegion(
        value: systemBars,
        child: services == null
            ? child!
            : AppScope(
                services: services,
                child: DefaultAssetBundle(
                  bundle: widget.dependencies.bundle,
                  child: child!,
                ),
              ),
      ),
      home: error != null
          ? LoadErrorScreen(
              error: error,
              onRetry: _load,
              onStartOver: _startOver,
            )
          : services == null
          ? const _LoadingScreen()
          : const _Start(),
    );
  }
}

/// The intro for a new player, the inbox for everyone else.
class _Start extends StatelessWidget {
  const _Start();

  @override
  Widget build(BuildContext context) => AppScope.of(context).player.hasBegun
      ? const HomeScreen()
      : const IntroScreen();
}

/// Loading takes a moment at most. Something to look at only appears when it
/// takes longer.
class _LoadingScreen extends StatefulWidget {
  const _LoadingScreen();

  @override
  State<_LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<_LoadingScreen> {
  bool _isSlow = false;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(
      const Duration(milliseconds: 500),
      () => setState(() => _isSlow = true),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: _isSlow
          ? const CircularProgressIndicator(semanticsLabel: 'Loading')
          : null,
    ),
  );
}
