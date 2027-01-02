import 'dart:async';

import 'package:flutter/material.dart';
import 'package:last_seen_207/app/app_navigator.dart';
import 'package:last_seen_207/app/app_scope.dart';
import 'package:last_seen_207/data/app_settings.dart';
import 'package:last_seen_207/features/settings/credits_screen.dart';
import 'package:last_seen_207/features/settings/hour_sheet.dart';
import 'package:last_seen_207/features/settings/settings_group.dart';
import 'package:last_seen_207/shared/confirm_sheet.dart';
import 'package:last_seen_207/shared/tab_page.dart';

/// Notifications, quiet hours, night mode, starting over, and the credits.
class SettingsPage extends StatelessWidget {
  /// Creates the page.
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => const TabPage(
    title: 'Settings',
    child: SingleChildScrollView(
      child: Column(
        children: [
          _NotificationsGroup(),
          _NightGroup(),
          _StoryGroup(),
          _AboutGroup(),
        ],
      ),
    ),
  );
}

class _NotificationsGroup extends StatelessWidget {
  const _NotificationsGroup();

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final controller = scope.settings;
    final settings = controller.value;
    final center = scope.notifications;
    final quiet = settings.quietHours;
    final isBlocked =
        settings.notifications &&
        settings.hasAnsweredPrompt &&
        !center.isAllowed;

    Future<void> pick({required bool isStart}) async {
      final hour = await pickHour(
        context,
        title: isStart ? 'Quiet from' : 'Quiet until',
        current: isStart ? quiet.start : quiet.end,
        unavailable: isStart ? quiet.end : quiet.start,
      );
      if (hour == null) return;
      controller.change(
        controller.value.copyWith(
          quietHours: isStart
              ? quiet.copyWith(start: hour)
              : quiet.copyWith(end: hour),
        ),
      );
    }

    return SettingsGroup(
      title: 'Notifications',
      rows: [
        SwitchListTile(
          value: center.isOn,
          onChanged: (isOn) =>
              isOn ? unawaited(center.turnOn()) : center.turnOff(),
          title: const Text('When someone writes'),
          subtitle: Text(
            isBlocked
                ? 'Your phone does not let this app show notifications.'
                : 'Tells you when a wait is over.',
          ),
        ),
        if (isBlocked)
          ListTile(
            title: const Text('Open the phone settings'),
            trailing: const Icon(Icons.open_in_new_rounded),
            onTap: () => unawaited(center.openPhoneSettings()),
          ),
        SwitchListTile(
          value: quiet.isOn,
          onChanged: (isOn) => controller.change(
            settings.copyWith(quietHours: quiet.copyWith(isOn: isOn)),
          ),
          title: const Text('Quiet hours'),
          subtitle: Text(
            quiet.isOn
                ? 'Messages wait until they are over.'
                : 'Off. Messages can arrive at night.',
          ),
        ),
        if (quiet.isOn) ...[
          ListTile(
            title: const Text('From'),
            trailing: Text(formatHour(context, quiet.start)),
            onTap: () => unawaited(pick(isStart: true)),
          ),
          ListTile(
            title: const Text('Until'),
            trailing: Text(formatHour(context, quiet.end)),
            onTap: () => unawaited(pick(isStart: false)),
          ),
        ],
      ],
    );
  }
}

class _NightGroup extends StatelessWidget {
  const _NightGroup();

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final controller = scope.settings;
    final settings = controller.value;
    final people = scope.player.peopleMet;
    return SettingsGroup(
      title: 'Night mode',
      note: people.isEmpty
          ? 'Once people have written to you, you can choose here who may do '
                'so during quiet hours.'
          : settings.quietHours.isOn
          ? 'Choose who may write to you during quiet hours.'
          : 'Quiet hours are off, so everyone may write at night.',
      rows: [
        for (final person in people)
          SwitchListTile(
            value: settings.nightCharacters.contains(person.id),
            onChanged: settings.quietHours.isOn
                ? (isOn) => controller.change(_allow(settings, person.id, isOn))
                : null,
            title: Text(person.name),
          ),
      ],
    );
  }

  static AppSettings _allow(AppSettings settings, String id, bool isAllowed) =>
      settings.copyWith(
        nightCharacters: {
          for (final other in settings.nightCharacters)
            if (other != id) other,
          if (isAllowed) id,
        },
      );
}

class _StoryGroup extends StatelessWidget {
  const _StoryGroup();

  Future<void> _startOver(BuildContext context) async {
    final scope = AppScope.read(context);
    final agreed = await confirm(
      context,
      title: 'Start over?',
      text:
          'This deletes your progress: every chat, every clue and your gems. '
          'It cannot be undone. Your settings stay as they are.',
      action: 'Delete my progress',
    );
    if (!agreed) return;
    await scope.player.reset();
    scope.navigator.openHome(HomeTab.messages);
  }

  @override
  Widget build(BuildContext context) => SettingsGroup(
    title: 'Story',
    rows: [
      ListTile(
        title: const Text('Start over'),
        subtitle: const Text('Deletes your progress, after asking you again.'),
        trailing: const Icon(Icons.restart_alt_rounded),
        onTap: () => unawaited(_startOver(context)),
      ),
    ],
  );
}

class _AboutGroup extends StatelessWidget {
  const _AboutGroup();

  @override
  Widget build(BuildContext context) => SettingsGroup(
    title: 'About',
    rows: [
      ListTile(
        title: const Text('Credits and licences'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () =>
            AppScope.read(context).navigator.open(const CreditsScreen()),
      ),
    ],
  );
}
