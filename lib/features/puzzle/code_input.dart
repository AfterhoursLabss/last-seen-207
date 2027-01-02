import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/engine/puzzle.dart';
import 'package:last_seen_207/shared/text_growth.dart';

/// Where the player types a code: one box for each character when the length
/// is known, and a plain field when it is not.
class CodeInput extends StatefulWidget {
  /// Creates the input.
  const CodeInput({
    super.key,
    required this.puzzle,
    required this.text,
    required this.onChanged,
    required this.onSubmitted,
  });

  /// The puzzle.
  final CodePuzzle puzzle;

  /// What is typed so far.
  final String text;

  /// Called for every change.
  final ValueChanged<String> onChanged;

  /// Called when the player presses "done" on the keyboard.
  final VoidCallback onSubmitted;

  @override
  State<CodeInput> createState() => _CodeInputState();
}

class _CodeInputState extends State<CodeInput> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.text,
  );
  final FocusNode _focus = FocusNode();

  @override
  void didUpdateWidget(CodeInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.text,
        selection: TextSelection.collapsed(offset: widget.text.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// The system field, which brings the keyboard. In front of the boxes it is
  /// see-through, but screen readers still find it.
  Widget _field({required String label, required bool isVisible}) => Semantics(
    label: label,
    child: TextField(
      controller: _controller,
      focusNode: _focus,
      onChanged: widget.onChanged,
      onSubmitted: (_) => widget.onSubmitted(),
      // Keeps the button below the field in view, above the keyboard.
      scrollPadding: const EdgeInsets.only(
        top: Space.x3,
        bottom: Space.x6 + Sizes.button,
      ),
      keyboardType: widget.puzzle.isNumeric
          ? TextInputType.number
          : TextInputType.text,
      textInputAction: TextInputAction.done,
      autocorrect: false,
      enableSuggestions: false,
      inputFormatters: [
        if (widget.puzzle.isNumeric) FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(widget.puzzle.digits),
      ],
      showCursor: isVisible,
      enableInteractiveSelection: isVisible,
      style: isVisible
          ? AppText.caption
          : AppText.caption.copyWith(color: Colors.transparent),
      decoration: isVisible
          ? const InputDecoration(
              filled: true,
              fillColor: AppColors.dusk,
              contentPadding: EdgeInsets.all(Space.x2),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(Radii.card)),
                borderSide: BorderSide(color: AppColors.glow),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(Radii.card)),
                borderSide: BorderSide(color: AppColors.glowText),
              ),
            )
          : const InputDecoration.collapsed(hintText: null),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final digits = widget.puzzle.digits;
    if (digits == null) return _field(label: 'Your answer', isVisible: true);
    final unit = widget.puzzle.isNumeric ? 'digits' : 'letters';
    return Stack(
      children: [
        ExcludeSemantics(
          child: ListenableBuilder(
            listenable: Listenable.merge([_focus, _controller]),
            builder: (context, _) => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < digits; i++) ...[
                  if (i > 0) const SizedBox(width: Space.x1),
                  Flexible(
                    child: _Box(
                      character: i < _controller.text.length
                          ? _controller.text[i].toUpperCase()
                          : '',
                      isNext: _focus.hasFocus && i == _controller.text.length,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: _field(label: 'Code, $digits $unit', isVisible: false),
        ),
      ],
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.character, required this.isNext});

  final String character;
  final bool isNext;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(maxWidth: Sizes.digitBox),
    height: Sizes.digitBox * min(textGrowth(context), 1.5),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.dusk,
      borderRadius: BorderRadius.circular(Radii.small),
      border: Border.all(
        color: isNext ? AppColors.glowText : AppColors.glow,
        width: isNext ? Sizes.hairline * 2 : Sizes.hairline,
      ),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(character, style: AppText.code),
    ),
  );
}
