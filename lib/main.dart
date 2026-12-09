import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'core/widgets/app_shell.dart';
import 'features/blog/controllers/blog_controller.dart';
import 'features/blog/data/blog_api.dart';
import 'features/main/providers/discover_provider.dart';
import 'features/main/services/product_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<CookieRequest>(create: (_) => CookieRequest()),
        ChangeNotifierProvider<BlogController>(
          create: (context) =>
              BlogController.online(BlogApi(context.read<CookieRequest>())),
        ),
        ChangeNotifierProvider<DiscoverProvider>(
          create: (context) =>
              DiscoverProvider(ProductService(context.read<CookieRequest>()))
                ..load(),
        ),
      ],
      child: MaterialApp(
        title: 'Spoonfed Mobile',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
          useMaterial3: true,
        ),
        home: const AppShell(),
      ),
    );
  }
}
