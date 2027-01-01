import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:last_seen_207/engine/puzzle.dart';
import 'package:last_seen_207/engine/story.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/features/chat/chat_screen.dart';

import '../support/harness.dart';
import '../support/story_files.dart';

/// Plays the whole season on the real screens, the way a player would.
class SeasonPlayer {
  SeasonPlayer(this.app, {required this.isPremium});

  final TestApp app;

  /// Whether to buy every premium reply and skip every wait and puzzle.
  final bool isPremium;

  final Story story = readRealStory();

  /// Everything that was used, to check that the test went everywhere.
  final Set<String> used = {};

  WidgetTester get tester => app.tester;

  StoryEngine get _engine => StoryEngine(story: story, clock: app.clock);

  bool _isVisible(Finder finder) => finder.hitTestable().evaluate().isNotEmpty;

  Future<void> _tap(Finder finder) async {
    await tester.ensureVisible(finder.first);
    await app.settle();
    await app.tap(finder.first);
  }

  /// Plays until the end screen of [episode] is open.
  Future<void> play(Episode episode) async {
    for (var step = 0; step < 1500; step++) {
      if (_isVisible(find.text('End of Episode ${episode.number}'))) return;
      if (_isVisible(find.text('Answer'))) {
        used.add('call');
        await app.tap(find.text('Answer'));
        continue;
      }
      if (_isVisible(find.text('Back to the chat'))) {
        await app.tap(find.text('Back to the chat'));
        continue;
      }
      final save = app.saved;
      expect(save.gems, greaterThanOrEqualTo(0));
      final status = _engine.statusOf(save);
      switch (status) {
        case AwaitingChoice(:final node, :final options):
          if (!await _showThread(node.threadId)) continue;
          final usable = [
            for (final state in options)
              if (!state.isLocked) state.option,
          ];
          final premium = usable.where((option) => option.gemCost > 0);
          final option = isPremium && premium.isNotEmpty
              ? premium.first
              : usable.firstWhere((option) => option.gemCost == 0);
          await _tap(find.text(option.text));
          if (option.gemCost > 0) {
            used.add('premium');
            await app.tap(find.textContaining('Use ').last);
          }
        case AwaitingPuzzle(:final threadId, :final puzzle):
          if (!await _showThread(threadId)) continue;
          await _tap(find.text('Work it out'));
          await _work(puzzle);
        case Waiting(:final node):
          if (isPremium) {
            if (!await _showThread(node.threadId!)) continue;
            used.add('skipped wait');
            await app.settle();
            expect(find.text('Skip').hitTestable(), findsOneWidget);
            await app.tap(find.text('Skip'));
          } else {
            used.add('wait');
            await tester.pump(node.duration);
          }
        case Ended(:final node) when _isVisible(find.text('Continue')):
          expect(node, isNotNull);
          await app.tap(find.text('Continue'));
        case Ended() when !_isVisible(find.byType(NavigationBar)):
          await tester.pageBack();
          await app.settle();
          await _readUnread();
        case Ended():
          await _readUnread();
        case Ready():
        case NotStarted():
          await tester.pump(const Duration(seconds: 1));
      }
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    }
    final texts = [
      for (final text in tester.widgetList<Text>(find.byType(Text))) text.data,
    ];
    fail('stuck at ${app.saved.current!.nodeId}, showing $texts');
  }

  /// Opens the first chat with something new in it.
  Future<void> _readUnread() async {
    final unread = find.bySemanticsLabel(RegExp('unread message'));
    if (_isVisible(unread)) await app.tap(unread.first);
  }

  /// Goes to a chat. False when that needs another look at the screen.
  Future<bool> _showThread(String threadId) async {
    final ready = find.byWidgetPredicate(
      (widget) => widget is ChatScreen && widget.threadId == threadId,
    );
    if (_isVisible(ready)) return true;
    if (!_isVisible(find.byType(NavigationBar))) {
      await tester.pageBack();
      await app.settle();
      return false;
    }
    await app.tap(find.text(story.threads[threadId]!.title));
    await app.settle();
    return true;
  }

  Future<void> _work(Puzzle puzzle) async {
    if (isPremium) {
      used.add('hint');
      await _tap(find.text('Show a hint'));
      for (var i = 0; i < puzzle.skipAfterAttempts; i++) {
        await _answer(puzzle, isRight: false);
      }
      used.add('skipped ${puzzle.runtimeType}');
      await _tap(find.text('Skip this puzzle'));
    } else {
      used.add('solved ${puzzle.runtimeType}');
      await _answer(puzzle, isRight: true);
    }
    await app.settle();
  }

  Future<void> _answer(Puzzle puzzle, {required bool isRight}) async {
    switch (puzzle) {
      case CodePuzzle(:final answers):
        await tester.enterText(
          find.byType(TextField),
          isRight ? answers.first : '0000',
        );
      case ChoosePuzzle(:final options, :final correct):
        final pick = options.firstWhere(
          (option) => (option.id == correct) == isRight,
        );
        await _tap(find.text(pick.text));
      case OrderPuzzle(:final items, :final correctOrder) when isRight:
        final order = [for (final item in items) item.id];
        for (final (goal, id) in correctOrder.indexed) {
          while (order.indexOf(id) > goal) {
            final at = order.indexOf(id);
            final text = items.firstWhere((item) => item.id == id).text;
            await _tap(find.byTooltip('Move up: $text'));
            order
              ..removeAt(at)
              ..insert(at - 1, id);
          }
        }
      case OrderPuzzle():
        break;
    }
    await tester.pump();
    await _tap(find.text('Try it'));
  }
}

void main() {
  for (final isPremium in [false, true]) {
    final how = isPremium
        ? 'with premium replies, hints and skips'
        : 'with free replies';
    testWidgets('the whole season on the real screens, $how', (tester) async {
      await usePhone(tester);
      final app = await TestApp.start(tester, gems: isPremium ? 40 : 0);
      await app.begin();
      final season = SeasonPlayer(app, isPremium: isPremium);
      final episodes = season.story.episodes;
      for (final episode in episodes) {
        await season.play(episode);

        // Everything is still there after the app was closed.
        final before = app.saved.toJson();
        await app.kill();
        await app.launch();
        await app.settle();
        expect(app.saved.toJson(), before);

        await app.tap(find.text('Episodes'));
        if (episode != episodes.last) {
          await app.tap(find.text('Start Episode ${episode.number + 1}'));
        }
      }
      expect(
        season.used,
        isPremium
            ? {
                'call',
                'premium',
                'hint',
                'skipped wait',
                'skipped CodePuzzle',
                'skipped OrderPuzzle',
                'skipped ChoosePuzzle',
              }
            : {
                'call',
                'wait',
                'solved CodePuzzle',
                'solved OrderPuzzle',
                'solved ChoosePuzzle',
              },
      );
      // Two premium replies in Episode 1 and one in Episode 2, a hint for each
      // puzzle, and every wait.
      expect(app.saved.gems, isPremium ? 40 - 8 - 3 - 4 : 0);
      expect(
        app.saved.evidence,
        isPremium ? contains('ev_letter') : isNot(contains('ev_letter')),
      );
    });
  }
}
