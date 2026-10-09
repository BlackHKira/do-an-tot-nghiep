// lib/app.dart
// Ứng dụng DHHShop — Material 3, themeMode theo hệ thống (prototype §3:
// light + dark đầy đủ ở app Flutter).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router.dart';
import 'core/theme.dart';

class DoAnTotNghiepApp extends ConsumerWidget {
  const DoAnTotNghiepApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'DHHShop',
      debugShowCheckedModeBanner: false,
      theme: AppTokens.light(),
      darkTheme: AppTokens.dark(),
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
