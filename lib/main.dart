import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import 'core/theme/spoonfed_theme.dart';
import 'core/widgets/app_shell.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Provider<CookieRequest>(
      create: (_) => CookieRequest(),
      child: MaterialApp(
        title: 'Spoonfed Mobile',
        debugShowCheckedModeBanner: false,
        theme: buildSpoonFeedTheme(),
        home: const AppShell(),
      ),
    );
  }
}
