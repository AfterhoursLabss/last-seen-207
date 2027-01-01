import 'package:flutter/material.dart';
import 'package:last_seen_207/app/theme/app_theme.dart';

/// The whole app.
class LastSeenApp extends StatelessWidget {
  /// Creates the app.
  const LastSeenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Last Seen 2:07',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const Scaffold(body: SizedBox.expand()),
    );
  }
}
