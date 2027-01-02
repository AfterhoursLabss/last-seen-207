import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/story_node.dart';
import 'package:last_seen_207/shared/durations.dart';
import 'package:last_seen_207/shared/smooth_size.dart';

/// What is left of a call in the chat: its length, and what was said.
class CallRecord extends StatefulWidget {
  /// Creates the record.
  const CallRecord({super.key, required this.node});

  /// The call.
  final CallNode node;

  @override
  State<CallRecord> createState() => _CallRecordState();
}

class _CallRecordState extends State<CallRecord> {
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final node = widget.node;
    return SmoothSize(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                node.isVideo ? Icons.videocam_rounded : Icons.call_rounded,
                size: Sizes.iconSmall,
                color: AppColors.glowText,
              ),
              const SizedBox(width: Space.half),
              Flexible(
                child: Text(
                  '${node.isVideo ? 'Video call' : 'Voice call'}, '
                  '${formatLength(node.duration)}',
                  style: AppText.smallStrong,
                ),
              ),
            ],
          ),
          if (_isOpen)
            for (final line in node.lines)
              Padding(
                padding: const EdgeInsets.only(top: Space.half),
                child: Text(line, style: AppText.body),
              ),
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => setState(() => _isOpen = !_isOpen),
            child: Text(_isOpen ? 'Hide what was said' : 'Read what was said'),
          ),
        ],
      ),
    );
  }
}
