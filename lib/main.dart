import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme.dart';
import 'features/auth/auth_screen.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const ProviderScope(child: DhhShopApp()));
}

class DhhShopApp extends StatelessWidget {
  const DhhShopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DHHShop',
      debugShowCheckedModeBanner: false,
      theme: AppTokens.light(),
      darkTheme: AppTokens.dark(),
      themeMode: ThemeMode.system,
      home: const AuthScreen(),
    );
  }
}
