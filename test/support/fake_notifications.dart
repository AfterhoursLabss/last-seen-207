import 'package:flutter/foundation.dart';
import 'package:last_seen_207/data/notification_service.dart';

/// A phone's notifications, in memory.
class FakeNotifications implements NotificationService {
  /// Creates the service. By default the phone has not been asked yet, and the
  /// player will say yes.
  FakeNotifications({this.isOn = false, this.willSayYes = true});

  /// Whether the phone lets notifications through.
  bool isOn;

  /// What the player answers when asked.
  bool willSayYes;

  /// Whether the plugin does not work at all.
  bool isBroken = false;

  /// The thread of the notification that starts the app.
  String? launchThread;

  /// What is planned now.
  PlannedNotification? planned;

  /// How often the player was asked.
  int timesAsked = 0;

  /// How often the phone's settings were opened.
  int timesOpenedSettings = 0;

  /// Taps a notification while the app runs.
  late ValueChanged<String> tap;

  @override
  Future<String?> start({required ValueChanged<String> onOpened}) async {
    if (isBroken) throw StateError('no notifications here');
    tap = onOpened;
    return launchThread;
  }

  @override
  Future<bool> isAllowed() async => isOn;

  @override
  Future<bool> askPermission() async {
    timesAsked++;
    return isOn = willSayYes;
  }

  @override
  Future<void> openPhoneSettings() async => timesOpenedSettings++;

  @override
  Future<void> plan(PlannedNotification notification) async =>
      planned = notification;

  @override
  Future<void> cancel() async => planned = null;
}
