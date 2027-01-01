import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:last_seen_207/app/app.dart';
import 'package:last_seen_207/data/key_value_store.dart';
import 'package:last_seen_207/data/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(
    LastSeenApp(
      dependencies: AppDependencies(
        bundle: rootBundle,
        store: PreferencesStore(),
        notifications: AndroidNotificationService(),
      ),
    ),
  );
}
