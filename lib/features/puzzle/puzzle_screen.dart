import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/puzzle.dart';
import 'package:last_seen_207/engine/story_engine.dart';
import 'package:last_seen_207/features/puzzle/choose_input.dart';
import 'package:last_seen_207/features/puzzle/code_input.dart';
import 'package:last_seen_207/features/puzzle/order_input.dart';
import 'package:last_seen_207/features/puzzle/puzzle_help.dart';
import 'package:last_seen_207/features/shop/gem_chip.dart';
import 'package:last_seen_207/features/shop/spend_sheets.dart';
import 'package:last_seen_207/shared/content_width.dart';
import 'package:last_seen_207/shared/scroll_area.dart';

/// A puzzle on its own screen, with hints and a way out.
class PuzzleScreen extends StatefulWidget {
  /// Creates the screen for a puzzle that is waiting.
  const PuzzleScreen({super.key, required this.status});

  /// The puzzle, as it was when the screen opened.
  final AwaitingPuzzle status;

  @override
  State<PuzzleScreen> createState() => _PuzzleScreenState();
}

class _PuzzleScreenState extends State<PuzzleScreen> {
  late AwaitingPuzzle _status = widget.status;
  late PuzzleAnswer _answer;
  bool _wasWrong = false;

  String get _nodeId => _status.node.id;

  @override
  void initState() {
    super.initState();
    _answer =
        AppScope.read(context).player.draftOf(_nodeId) ??
        switch (_status.puzzle) {
          CodePuzzle() => const CodeAnswer(''),
          OrderPuzzle(:final items) => OrderAnswer([
            for (final item in items) item.id,
          ]),
          ChoosePuzzle() => const ChooseAnswer(''),
        };
  }

  void _change(PuzzleAnswer answer, {bool wasWrong = false}) {
    AppScope.read(context).player.keepDraft(_nodeId, answer);
    setState(() {
      _answer = answer;
      _wasWrong = wasWrong;
    });
  }

  bool get _isComplete => switch ((_status.puzzle, _answer)) {
    (CodePuzzle(:final digits?), CodeAnswer(:final text)) =>
      text.length == digits,
    (_, CodeAnswer(:final text)) => text.trim().isNotEmpty,
    (_, ChooseAnswer(:final optionId)) => optionId.isNotEmpty,
    (_, OrderAnswer()) => true,
  };

  void _submit() {
    if (!_isComplete) return;
    final result = AppScope.read(context).player.answer(_nodeId, _answer);
    switch (result) {
      case Accepted():
        unawaited(HapticFeedback.lightImpact());
        Navigator.pop(context);
      case WrongAnswer():
        unawaited(HapticFeedback.mediumImpact());
        // A code is typed again. An order is only adjusted.
        _change(switch (_answer) {
          CodeAnswer() => const CodeAnswer(''),
          ChooseAnswer() => const ChooseAnswer(''),
          final OrderAnswer order => order,
        }, wasWrong: true);
      case NotEnoughGems():
      case Refused():
        break;
    }
  }

  void _showHint() {
    final result = AppScope.read(context).player.showHint(_nodeId);
    if (result case NotEnoughGems(:final cost)) {
      unawaited(
        showNotEnoughGems(
          context,
          cost: cost,
          instead: 'You can also go on without the hint.',
        ),
      );
    }
  }

  void _skip() {
    if (AppScope.read(context).player.skipPuzzle(_nodeId) is Accepted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = AppScope.of(context).player;
    // Once it is solved the story moves on, while this screen still fades out.
    final now = player.status;
    if (now is AwaitingPuzzle && now.node.id == _nodeId) _status = now;
    final puzzle = _status.puzzle;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Puzzle'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: Space.x1),
            child: GemChip(),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ScrollArea(
          padding: const EdgeInsets.all(Space.x2),
          child: ContentWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(puzzle.title, style: AppText.title),
                ),
                const SizedBox(height: Space.x1),
                Text(puzzle.prompt, style: AppText.body),
                const SizedBox(height: Space.x3),
                _input(puzzle),
                if (_wasWrong) ...[
                  const SizedBox(height: Space.x2),
                  _WrongLine(canSkip: _status.canSkip),
                ],
                const SizedBox(height: Space.x3),
                FilledButton(
                  onPressed: _isComplete ? _submit : null,
                  child: const Text('Try it', textAlign: TextAlign.center),
                ),
                const SizedBox(height: Space.x4),
                PuzzleHelp(status: _status, onHint: _showHint, onSkip: _skip),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _input(Puzzle puzzle) => switch ((puzzle, _answer)) {
    (final CodePuzzle puzzle, CodeAnswer(:final text)) => CodeInput(
      puzzle: puzzle,
      text: text,
      onChanged: (text) => _change(CodeAnswer(text)),
      onSubmitted: _submit,
    ),
    (final OrderPuzzle puzzle, OrderAnswer(:final itemIds)) => OrderInput(
      puzzle: puzzle,
      itemIds: itemIds,
      onChanged: (ids) => _change(OrderAnswer(ids)),
    ),
    (final ChoosePuzzle puzzle, ChooseAnswer(:final optionId)) => ChooseInput(
      puzzle: puzzle,
      optionId: optionId,
      onChanged: (id) => _change(ChooseAnswer(id)),
    ),
    _ => throw StateError('an answer to another puzzle'),
  };
}

class _WrongLine extends StatelessWidget {
  const _WrongLine({required this.canSkip});

  /// Whether to point at the way out. It can be out of sight.
  final bool canSkip;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: Space.half),
          child: Icon(
            Icons.close_rounded,
            size: Sizes.iconSmall,
            color: AppColors.paper,
          ),
        ),
        const SizedBox(width: Space.x1),
        Expanded(
          child: Text(
            canSkip
                ? "That isn't it. Try again, or skip it below."
                : "That isn't it. Look again, and try once more.",
            style: AppText.bodyStrong,
          ),
        ),
      ],
    ),
  );
}
