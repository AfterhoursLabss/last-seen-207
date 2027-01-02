import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/shared/content_width.dart';
import 'package:last_seen_207/shared/message_state.dart';

/// A font, and where its licence is.
final class FontCredit {
  const FontCredit._({
    required this.name,
    required this.holder,
    required this.licence,
  });

  /// The fonts in this app.
  static const List<FontCredit> all = [
    FontCredit._(
      name: 'Figtree',
      holder: 'Copyright 2022 The Figtree Project Authors',
      licence: 'assets/fonts/OFL-Figtree.txt',
    ),
    FontCredit._(
      name: 'Tenor Sans',
      holder: 'Copyright 2011 Denis Masharov',
      licence: 'assets/fonts/OFL-TenorSans.txt',
    ),
  ];

  /// The font's name.
  final String name;

  /// Who holds the copyright.
  final String holder;

  /// The asset with the licence text.
  final String licence;
}

/// The full licence of a font.
class FontLicenceScreen extends StatefulWidget {
  /// Creates the screen.
  const FontLicenceScreen({super.key, required this.font});

  /// The font.
  final FontCredit font;

  @override
  State<FontLicenceScreen> createState() => _FontLicenceScreenState();
}

class _FontLicenceScreenState extends State<FontLicenceScreen> {
  Future<String>? _text;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _text ??= DefaultAssetBundle.of(context).loadString(widget.font.licence);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.font.name)),
    body: FutureBuilder(
      future: _text,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const MessageState(
            icon: Icons.description_outlined,
            title: 'The licence did not open',
            text: 'It is also on openfontlicense.org.',
          );
        }
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.x2),
            child: ContentWidth(
              child: Text(snapshot.data ?? '', style: AppText.small),
            ),
          ),
        );
      },
    ),
  );
}
