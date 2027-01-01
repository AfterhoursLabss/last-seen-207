import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:last_seen_207/app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const LastSeenApp());
}
