import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';
import 'package:last_seen_207/app/theme/palette.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(
    MaterialApp(
      title: 'Last Seen 2:07',
      theme: buildAppTheme(Palette.light),
      darkTheme: buildAppTheme(Palette.dark),
      home: Scaffold(
        body: Center(child: Text('Last Seen 2:07', style: AppText.title)),
      ),
    ),
  );
}
