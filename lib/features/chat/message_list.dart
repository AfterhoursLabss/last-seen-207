import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/story_player.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/game_state.dart';
import 'package:last_seen_207/engine/story.dart';
import 'package:last_seen_207/engine/story_node.dart';
import 'package:last_seen_207/features/chat/bubble.dart';
import 'package:last_seen_207/features/chat/call_record.dart';
import 'package:last_seen_207/features/chat/keep_place_physics.dart';
import 'package:last_seen_207/features/chat/photo.dart';
import 'package:last_seen_207/features/chat/typing_indicator.dart';
import 'package:last_seen_207/features/chat/voice_note.dart';
import 'package:last_seen_207/features/evidence/evidence_screen.dart';
import 'package:last_seen_207/shared/avatar.dart';

/// Everything said in one thread, with the newest at the bottom.
///
/// New messages slide in while the player is at the bottom. When the player
/// reads older ones the view holds still, and a button leads back down.
///
/// The whole thread is laid out at once, so heights are exact and the view can
/// hold still to the pixel. A season's thread is a few hundred short lines.
class MessageList extends StatefulWidget {
  /// Creates the list.
  const MessageList({super.key, required this.thread});

  /// The thread to show.
  final ChatThread thread;

  @override
  State<MessageList> createState() => _MessageListState();
}

class _MessageListState extends State<MessageList> {
  final ScrollController _controller = ScrollController();

  /// How many entries were there when the chat was opened. They do not slide
  /// in.
  int? _openedWith;
  int _count = 0;
  bool _isAway = false;
  bool _hasNewBelow = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    final away = _controller.offset > KeepPlacePhysics.followWithin;
    if (away == _isAway) return;
    setState(() {
      _isAway = away;
      if (!away) _hasNewBelow = false;
    });
  }

  void _goToNewest() {
    if (!_controller.hasClients) return;
    final duration = Motion.of(context, Motion.medium);
    if (duration == Duration.zero) {
      _controller.jumpTo(0);
    } else {
      _controller.animateTo(0, duration: duration, curve: Motion.curve);
    }
  }

  /// Notices what arrived since the last build.
  void _track(List<ChatEntry> entries) {
    _openedWith ??= entries.length;
    if (entries.length <= _count) {
      _count = entries.length;
      return;
    }
    final isFirstBuild = _count == 0;
    _count = entries.length;
    if (isFirstBuild) return;
    if (entries.last.event.kind == EventKind.reply) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goToNewest());
    } else if (_isAway) {
      _hasNewBelow = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = AppScope.of(context).player;
    final entries = player.entriesOf(widget.thread.id);
    final typing = player.typing?.threadId == widget.thread.id
        ? player.typing!.node
        : null;
    _track(entries);
    return Stack(
      children: [
        Positioned.fill(
          child: SingleChildScrollView(
            controller: _controller,
            reverse: true,
            physics: const KeepPlacePhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: Space.x2,
              vertical: Space.x1,
            ),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: Sizes.maxContentWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < entries.length; i++)
                      _Arrival(
                        key: ValueKey(i),
                        isNew: i >= _openedWith!,
                        child: _EntryView(
                          entry: entries[i],
                          previous: i == 0 ? null : entries[i - 1],
                          thread: widget.thread,
                          receipt: _receiptFor(entries, i, typing),
                          isNewest: i == entries.length - 1,
                        ),
                      ),
                    _TypingRow(node: typing, story: player.story),
                    const SizedBox(height: Space.x1),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_isAway)
          Positioned(
            left: Space.x2,
            right: Space.x2,
            bottom: Space.x1,
            child: Center(
              child: FilledButton.icon(
                style: quietButtonStyle,
                onPressed: _goToNewest,
                icon: const Icon(Icons.arrow_downward_rounded),
                label: Text(_hasNewBelow ? 'New messages' : 'Latest'),
              ),
            ),
          ),
      ],
    );
  }

  /// "Read" or "Delivered" under the player's newest reply, and nothing under
  /// the others.
  static String? _receiptFor(
    List<ChatEntry> entries,
    int index,
    SpokenNode? typing,
  ) {
    if (entries[index].event.kind != EventKind.reply) return null;
    final after = entries.skip(index + 1);
    if (after.any((entry) => entry.event.kind == EventKind.reply)) return null;
    final isRead = typing != null || after.any((entry) => entry.from != null);
    return isRead ? 'Read' : 'Delivered';
  }
}

/// One entry, drawn as whatever it is.
class _EntryView extends StatelessWidget {
  const _EntryView({
    required this.entry,
    required this.previous,
    required this.thread,
    required this.receipt,
    required this.isNewest,
  });

  final ChatEntry entry;
  final ChatEntry? previous;
  final ChatThread thread;
  final String? receipt;
  final bool isNewest;

  @override
  Widget build(BuildContext context) {
    final startsEpisode = previous?.episode != entry.episode;
    final content = Semantics(
      liveRegion: isNewest && entry.from != null,
      child: _content(context, startsRun: startsEpisode || _startsRun),
    );
    if (!startsEpisode) return content;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EpisodeHeading(
          number: entry.episode.number,
          title: entry.episode.title,
        ),
        content,
      ],
    );
  }

  /// Whether someone else, or nobody, came before this.
  bool get _startsRun {
    final previous = this.previous;
    if (previous == null) return true;
    if (entry.event.kind == EventKind.reply) {
      return previous.event.kind != EventKind.reply;
    }
    return entry.from == null || entry.from != previous.from;
  }

  Widget _content(BuildContext context, {required bool startsRun}) {
    final story = AppScope.read(context).player.story;
    switch (entry.event.kind) {
      case EventKind.reply:
        return _Reply(
          text: entry.reply!,
          receipt: receipt,
          startsRun: startsRun,
        );
      case EventKind.evidence:
        final item = story.evidence[entry.event.evidenceId]!;
        return NoteLine(
          icon: Icons.push_pin_outlined,
          text: 'Added to the Evidence Board: ${item.title}',
          onTap: () =>
              AppScope.read(context).navigator.open(EvidenceScreen(clue: item)),
        );
      case EventKind.solved:
      case EventKind.skipped:
        final puzzle =
            entry.episode.puzzles[switch (entry.node) {
              PuzzleNode(:final puzzleId) => puzzleId,
              _ => '',
            }];
        final title = puzzle?.title ?? '';
        return entry.event.kind == EventKind.solved
            ? NoteLine(icon: Icons.check_rounded, text: 'You solved it: $title')
            : NoteLine(
                icon: Icons.skip_next_rounded,
                text: 'You skipped it: $title',
              );
      case EventKind.line:
        break;
    }
    final node = entry.node;
    if (node is SystemNode) return SystemLine(node.text);
    if (node is! SpokenNode) return const SizedBox.shrink();
    final character = story.characters[node.from]!;
    return Bubble(
      isPlayer: false,
      startsRun: startsRun,
      sender: thread.isGroup ? character.shortName : null,
      senderColor: characterColor(character, AppColors.ink),
      padding: node is ImageNode
          ? const EdgeInsets.all(Space.x1)
          : Bubble.textPadding,
      child: switch (node) {
        MessageNode(:final text) => Text(text, style: AppText.body),
        VoiceNode() => VoiceNote(node: node),
        ImageNode() => Photo(node: node),
        CallNode() => CallRecord(node: node),
      },
    );
  }
}

class _Reply extends StatelessWidget {
  const _Reply({
    required this.text,
    required this.receipt,
    required this.startsRun,
  });

  final String text;
  final String? receipt;
  final bool startsRun;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Semantics(
        label: 'You: $text',
        excludeSemantics: true,
        child: Bubble(
          isPlayer: true,
          startsRun: startsRun,
          child: Text(text, style: AppText.body),
        ),
      ),
      if (receipt != null)
        Padding(
          padding: const EdgeInsets.only(top: Space.half, right: Space.half),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                receipt == 'Read' ? Icons.done_all_rounded : Icons.done_rounded,
                size: Sizes.iconSmall,
                color: receipt == 'Read' ? AppColors.glowText : AppColors.mist,
              ),
              const SizedBox(width: Space.half),
              Text(receipt!, style: AppText.small),
            ],
          ),
        ),
    ],
  );
}

/// Grows from nothing when [isNew], so the chat scrolls up smoothly.
class _Arrival extends StatefulWidget {
  const _Arrival({super.key, required this.isNew, required this.child});

  final bool isNew;
  final Widget child;

  @override
  State<_Arrival> createState() => _ArrivalState();
}

class _ArrivalState extends State<_Arrival>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.medium,
    value: widget.isNew ? 0 : 1,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Motion.curve,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isCompleted) return;
    if (Motion.isReduced(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizeTransition(
    sizeFactor: _curve,
    alignment: Alignment.topCenter,
    child: FadeTransition(opacity: _curve, child: widget.child),
  );
}

/// The typing indicator. It folds away as the message takes its place.
class _TypingRow extends StatefulWidget {
  const _TypingRow({required this.node, required this.story});

  final SpokenNode? node;
  final Story story;

  @override
  State<_TypingRow> createState() => _TypingRowState();
}

class _TypingRowState extends State<_TypingRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curve;
  SpokenNode? _shown;

  @override
  void initState() {
    super.initState();
    _shown = widget.node;
    _controller = AnimationController(
      vsync: this,
      duration: Motion.medium,
      value: widget.node == null ? 0 : 1,
    );
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Motion.curve,
      // The mirror image of an arriving message, so the two heights add up and
      // the chat does not overshoot.
      reverseCurve: Motion.curve.flipped,
    );
  }

  @override
  void didUpdateWidget(_TypingRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    final node = widget.node;
    if (node != null) _shown = node;
    if (Motion.isReduced(context)) {
      _controller.value = node == null ? 0 : 1;
    } else if (node == null) {
      _controller.reverse();
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    if (shown == null) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) =>
          _controller.isDismissed ? const SizedBox.shrink() : child!,
      child: SizeTransition(
        sizeFactor: _curve,
        alignment: Alignment.topCenter,
        child: FadeTransition(
          opacity: _curve,
          child: TypingIndicator(
            node: shown,
            name: widget.story.characters[shown.from]!.shortName,
          ),
        ),
      ),
    );
  }
}
