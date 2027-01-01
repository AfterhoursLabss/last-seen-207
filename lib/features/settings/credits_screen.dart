import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:last_seen_207/features/intro/intro_screen.dart';
import 'package:last_seen_207/features/settings/licence_screen.dart';
import 'package:last_seen_207/features/settings/settings_group.dart';
import 'package:last_seen_207/shared/content_width.dart';

/// Who made the app, and the licences of what it is made of.
class CreditsScreen extends StatelessWidget {
  /// Creates the screen.
  const CreditsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final navigator = AppScope.read(context).navigator;
    return Scaffold(
      appBar: AppBar(title: const Text('Credits')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: ContentWidth(
            child: Column(
              children: [
                const SettingsGroup(
                  title: 'Last Seen 2:07',
                  rows: [
                    ListTile(
                      title: Text('Made by AfterHours Labs'),
                      subtitle: Text('Story, design and code'),
                    ),
                    ListTile(
                      title: Text('Fiction'),
                      subtitle: Text(fictionNote),
                    ),
                  ],
                ),
                SettingsGroup(
                  title: 'Fonts',
                  note: 'Both are free under the SIL Open Font License.',
                  rows: [
                    for (final font in FontCredit.all)
                      ListTile(
                        title: Text(font.name),
                        subtitle: Text(font.holder),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () =>
                            navigator.open(FontLicenceScreen(font: font)),
                      ),
                  ],
                ),
                SettingsGroup(
                  title: 'Software',
                  rows: [
                    ListTile(
                      title: const Text('Open source software'),
                      subtitle: const Text('Flutter and the packages it uses'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => navigator.open(
                        LicensePage(
                          applicationName: 'Last Seen 2:07',
                          applicationLegalese: 'AfterHours Labs',
                          applicationIcon: Padding(
                            padding: const EdgeInsets.all(Space.x1),
                            child: Text('2:07', style: AppText.display),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
