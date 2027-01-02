import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_navigator.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/engine/transcript.dart';
import 'package:last_seen_207/features/chat/call_record.dart';
import 'package:last_seen_207/features/chat/grow_in.dart';
import 'package:last_seen_207/features/chat/lines.dart';
import 'package:last_seen_207/features/chat/message_bubble.dart';
import 'package:last_seen_207/features/chat/newest_physics.dart';
import 'package:last_seen_207/features/chat/typing_bubble.dart';
import 'package:last_seen_207/features/chats/preview.dart';
import 'package:last_seen_207/shared/content_width.dart';
import 'package:last_seen_207/shared/dates.dart';

/// Everything in a chat, from old to new.
///
/// What was there when the chat was opened lies above a line that never moves.
/// What comes after it lies below. So whoever reads older messages stays where
/// they are, and whoever is at the bottom sees the new ones push the others up.
class ChatFeed extends StatefulWidget {
  /// Creates the feed.
  const ChatFeed({
    super.key,
    required this.chat,
    required this.log,
    required this.unseen,
  });

  /// The chat.
  final String chat;

  /// What is in it.
  final ChatLog log;

  /// How many entries were new when the chat was opened.
  final int unseen;

  @override
  State<ChatFeed> createState() => _ChatFeedState();
}

/// One line of the feed: a day, the mark for new messages, or an entry.
typedef _Row = ({DateTime? day, int? entry, int? unread});

class _ChatFeedState extends State<ChatFeed> {
  static const Key _center = ValueKey('opened here');

  final ScrollController _scroll = ScrollController();
  final GlobalKey _typing = GlobalKey();

  /// New entries that are still growing, and the height from which they grow.
  final Map<String, double> _growing = {};

  /// Entries up to here were there when the chat was opened.
  late final int _split = widget.log.entries.length - widget.unseen;
  late final int _unread = countUnread(widget.log, widget.unseen);
  late int _known = widget.log.entries.length;
  bool _isAtNewest = true;
  int _missed = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    if (widget.unseen > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showUnread());
    }
  }

  /// Puts the first new message into the upper part of the screen.
  void _showUnread() {
    if (!mounted || !_scroll.hasClients) return;
    final position = _scroll.position;
    _scroll.jumpTo(
      math.max(position.minScrollExtent, -0.75 * position.viewportDimension),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The scope tells when the story has moved on.
    AppScope.of(context);
    final entries = widget.log.entries;
    if (entries.length <= _known) return;
    final height = _typing.currentContext?.size?.height ?? 0;
    for (var i = _known; i < entries.length; i++) {
      _growing[entries[i].id] = i == _known ? height : 0;
    }
    if (!_isAtNewest)
      _missed += countUnread(widget.log, entries.length - _known);
    _known = entries.length;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    final isAtNewest = NewestPhysics.isAtNewest(_scroll.position);
    if (isAtNewest == _isAtNewest) return;
    setState(() {
      _isAtNewest = isAtNewest;
      if (isAtNewest) _missed = 0;
    });
  }

  void _toNewest() {
    final position = _scroll.position;
    if (Motion.isReduced(context)) {
      _scroll.jumpTo(position.minScrollExtent);
      return;
    }
    // A long way would take a long time: most of it is skipped.
    final near = position.minScrollExtent + position.viewportDimension;
    if (position.pixels > near) _scroll.jumpTo(near);
    _scroll.animateTo(
      position.minScrollExtent,
      duration: Motion.medium,
      curve: Motion.curve,
    );
  }

  List<_Row> _rows(int from, int to) {
    final entries = widget.log.entries;
    return [
      if (from == _split && _unread > 0)
        (day: null, entry: null, unread: _unread),
      for (var i = from; i < to; i++) ...[
        if (i == 0 || !isSameDay(entries[i - 1].time, entries[i].time))
          (day: entries[i].time, entry: null, unread: null),
        (day: null, entry: i, unread: null),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final director = AppScope.read(context).director;
    final entries = widget.log.entries;
    final older = _rows(0, _split);
    final newer = _rows(_split, entries.length);
    final activity = director.activity;
    final typing =
        activity != null &&
            activity.chat == widget.chat &&
            activity.person != null
        ? activity
        : null;
    final isGroup = director.story.chats[widget.chat]!.isGroup;
    final read = _lastOfOthers(isTyping: typing != null);
    Widget rowAt(_Row row) => _build(row, read: read, isGroup: isGroup);

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: director.hurry,
            child: CustomScrollView(
              controller: _scroll,
              reverse: true,
              center: _center,
              physics: const NewestPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                const SliverToBoxAdapter(child: SizedBox(height: Space.x1)),
                if (typing != null)
                  SliverToBoxAdapter(
                    child: _Place(
                      key: _typing,
                      top: Space.x1,
                      child: TypingBubble(activity: typing, isGroup: isGroup),
                    ),
                  ),
                SliverList.builder(
                  itemCount: newer.length,
                  itemBuilder: (context, index) => rowAt(newer[index]),
                ),
                SliverList.builder(
                  key: _center,
                  itemCount: older.length,
                  itemBuilder: (context, index) =>
                      rowAt(older[older.length - 1 - index]),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: Space.x2)),
              ],
            ),
          ),
        ),
        Positioned(
          right: Space.x1,
          bottom: Space.x1,
          child: AnimatedSwitcher(
            duration: Motion.of(context, Motion.short),
            child: _isAtNewest
                ? const SizedBox.shrink()
                : _NewestButton(missed: _missed, onPressed: _toNewest),
          ),
        ),
      ],
    );
  }

  /// The place of the last thing that somebody else did. Everything that the
  /// player wrote before it was read.
  int _lastOfOthers({required bool isTyping}) {
    final entries = widget.log.entries;
    if (isTyping) return entries.length;
    return entries.lastIndexWhere(
      (entry) => switch (entry) {
        MessageEntry(:final isMine) => !isMine,
        CallEntry(:final isMissed) => !isMissed,
        _ => false,
      },
    );
  }

  Widget _build(_Row row, {required int read, required bool isGroup}) {
    final day = row.day;
    if (day != null)
      return _Place(
        top: Space.x1,
        child: DayLine(day: day),
      );
    final unread = row.unread;
    if (unread != null) return UnreadLine(count: unread);

    final index = row.entry!;
    final entries = widget.log.entries;
    final entry = entries[index];
    bool isRun(int a, int b) {
      if (b == _split && _unread > 0) return false;
      final (before, after) = (entries[a], entries[b]);
      return before is MessageEntry &&
          after is MessageEntry &&
          before.person == after.person &&
          isSameDay(before.time, after.time);
    }

    final startsRun = index == 0 || !isRun(index - 1, index);
    final endsRun = index == entries.length - 1 || !isRun(index, index + 1);
    final navigator = AppScope.read(context).navigator;
    final child = switch (entry) {
      MessageEntry() => MessageBubble(
        entry: entry,
        isGroup: isGroup,
        startsRun: startsRun,
        endsRun: endsRun,
        ticks: !entry.isMine
            ? null
            : widget.log.ticks == Ticks.read && index > read
            ? Ticks.delivered
            : widget.log.ticks,
      ),
      NoteEntry(:final text) => NoteLine(text: text),
      ClueEntry(:final clue) => EventLine(
        icon: Icons.push_pin_rounded,
        text: 'On the board: ${clue.title}',
        onTap: () => navigator.openHome(HomeTab.board),
      ),
      PuzzleEntry(:final puzzle, :final wasShown) => EventLine(
        icon: wasShown ? Icons.visibility_rounded : Icons.extension_rounded,
        text: wasShown
            ? '${puzzle.text.title}: you looked at the answer'
            : 'Solved: ${puzzle.text.title}',
      ),
      WindowEntry(:final isOpening) => WindowLine(
        time: entry.time,
        isOpening: isOpening,
      ),
      CallEntry() => CallRecord(entry: entry),
    };
    final placed = _Place(
      key: ValueKey(entry.id),
      top: startsRun ? Space.x1 : Space.half / 2,
      child: child,
    );
    final from = _growing[entry.id];
    if (from == null) return placed;
    return GrowIn(
      key: ValueKey(entry.id),
      from: from,
      onDone: () => _growing.remove(entry.id),
      child: placed,
    );
  }
}

/// The margins of a line.
class _Place extends StatelessWidget {
  const _Place({super.key, required this.top, required this.child});

  final double top;
  final Widget child;

  @override
  Widget build(BuildContext context) => ContentWidth(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        Space.x1 + Space.half,
        top,
        Space.x1 + Space.half,
        0,
      ),
      child: child,
    ),
  );
}

/// Leads back to the newest message, and says how many came in the meantime.
class _NewestButton extends StatelessWidget {
  const _NewestButton({required this.missed, required this.onPressed});

  final int missed;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: missed > 0 ? '$missed new messages, go down' : 'Go down',
      excludeSemantics: true,
      onTap: onPressed,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: colors.surface,
            shape: CircleBorder(side: BorderSide(color: colors.line)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: const SizedBox.square(
                dimension: Sizes.tapTarget,
                child: Icon(Icons.keyboard_arrow_down_rounded),
              ),
            ),
          ),
          if (missed > 0)
            Positioned(
              top: -Space.half,
              left: -Space.half,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.x1,
                    vertical: Space.half / 2,
                  ),
                  decoration: BoxDecoration(
                    color: colors.mine,
                    borderRadius: BorderRadius.circular(Radii.large),
                  ),
                  child: Text(
                    '$missed',
                    style: AppText.tinyStrong.tint(colors.onMine),
                    textScaler: TextScaler.noScaling,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
