import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/node.dart';
import 'package:last_seen_207/engine/transcript.dart';
import 'package:last_seen_207/shared/content_width.dart';
import 'package:last_seen_207/shared/dates.dart';

/// Everything that was said in a call, to read again.
class CallWordsScreen extends StatelessWidget {
  /// Creates the screen.
  const CallWordsScreen({super.key, required this.entry});

  /// The call.
  final CallEntry entry;

  @override
  Widget build(BuildContext context) {
    final end = entry.end;
    return Scaffold(
      appBar: AppBar(title: Text(entry.isVideo ? 'Video call' : 'Voice call')),
      body: ListView.builder(
        padding: EdgeInsets.fromLTRB(
          Space.x2,
          0,
          Space.x2,
          Space.x3 + MediaQuery.paddingOf(context).bottom,
        ),
        itemCount: entry.lines.length + 1,
        itemBuilder: (context, index) => ContentWidth(
          child: index == 0
              ? Padding(
                  padding: const EdgeInsets.only(bottom: Space.x2),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      [
                        formatDay(entry.time),
                        formatTime(context, entry.time),
                        if (end != null)
                          formatLength(end.difference(entry.time)),
                      ].join('  ·  '),
                      style: AppText.small.tint(context.colors.soft),
                    ),
                  ),
                )
              : _Words(
                  entry.lines[index - 1],
                  isFirst:
                      index == 1 ||
                      entry.lines[index - 2].person !=
                          entry.lines[index - 1].person ||
                      entry.lines[index - 2].node is! LineNode,
                ),
        ),
      ),
    );
  }
}

class _Words extends StatelessWidget {
  const _Words(this.line, {required this.isFirst});

  final CallLine line;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    final director = AppScope.read(context).director;
    final colors = context.colors;
    final person = line.person;
    final node = line.node;
    if (node is SoundNode) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.x1),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(line.text, style: AppText.small.tint(colors.soft)),
        ),
      );
    }
    final name = person == null ? 'You' : director.nameOf(person);
    return Padding(
      padding: EdgeInsets.only(top: isFirst ? Space.x2 : Space.half),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isFirst || node is SheetNode)
            Text(
              node is SheetNode ? 'On paper' : name,
              style: AppText.smallStrong.tint(
                person == null
                    ? colors.accent
                    : colors.person(director.story.people[person]!.tone),
              ),
            ),
          Text(
            line.text,
            style: node is SheetNode
                ? AppText.handLarge.tint(colors.text)
                : AppText.body,
          ),
        ],
      ),
    );
  }
}
