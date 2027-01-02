import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:last_seen_207/app/theme/tokens.dart';
import 'package:timezone/timezone.dart' as tz;

/// A notification that is to come.
@immutable
final class PlannedNotification {
  /// Creates the notification.
  const PlannedNotification({
    required this.threadId,
    required this.title,
    required this.text,
    required this.at,
  });

  /// The thread that opens when it is tapped.
  final String threadId;

  /// The first line.
  final String title;

  /// The second line.
  final String text;

  /// When it arrives.
  final DateTime at;

  @override
  bool operator ==(Object other) =>
      other is PlannedNotification &&
      other.threadId == threadId &&
      other.title == title &&
      other.text == text &&
      other.at == at;

  @override
  int get hashCode => Object.hash(threadId, title, text, at);

  @override
  String toString() => 'PlannedNotification($threadId, $at, $title: $text)';
}

/// Shows notifications on the phone. At most one is planned at a time, because
/// the story is only ever waiting for one thing.
abstract interface class NotificationService {
  /// Gets ready. [onOpened] is called with the thread of every notification
  /// that is tapped while the app runs. Returns the thread of the one that
  /// started the app, if there was one.
  Future<String?> start({required ValueChanged<String> onOpened});

  /// Whether the phone lets this app show notifications.
  Future<bool> isAllowed();

  /// Asks the player for permission. Android shows its question twice at most,
  /// and after that says no by itself.
  Future<bool> askPermission();

  /// Opens this app's page in the phone's settings.
  Future<void> openPhoneSettings();

  /// Plans [notification], in place of the one before.
  Future<void> plan(PlannedNotification notification);

  /// Forgets the planned notification, and takes back one that is showing.
  Future<void> cancel();
}

/// Uses Android's notifications.
final class AndroidNotificationService implements NotificationService {
  /// Creates the service.
  AndroidNotificationService();

  /// The icon in `android/app/src/main/res/drawable`. `res/raw/keep.xml` keeps
  /// it in the release build.
  static const String icon = 'ic_notification';

  static const int _id = 207;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  AndroidFlutterLocalNotificationsPlugin get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()!;

  @override
  Future<String?> start({required ValueChanged<String> onOpened}) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(icon),
      ),
      onDidReceiveNotificationResponse: (response) {
        final threadId = response.payload;
        if (threadId != null) onOpened(threadId);
      },
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch == null || !launch.didNotificationLaunchApp) return null;
    return launch.notificationResponse?.payload;
  }

  @override
  Future<bool> isAllowed() async =>
      await _android.areNotificationsEnabled() ?? false;

  @override
  Future<bool> askPermission() async =>
      await _android.requestNotificationsPermission() ?? false;

  @override
  Future<void> openPhoneSettings() => _plugin.openAppNotificationSettings();

  @override
  Future<void> plan(PlannedNotification notification) => _plugin.zonedSchedule(
    id: _id,
    title: notification.title,
    body: notification.text,
    payload: notification.threadId,
    // A moment is the same in every time zone.
    scheduledDate: tz.TZDateTime.from(notification.at, tz.UTC),
    // Exact alarms are for alarm clocks. A message may be a little late.
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    notificationDetails: const NotificationDetails(
      android: AndroidNotificationDetails(
        'story',
        'Messages from the story',
        channelDescription: 'When someone writes after a wait.',
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.message,
        color: AppColors.glow,
      ),
    ),
  );

  @override
  Future<void> cancel() => _plugin.cancel(id: _id);
}
