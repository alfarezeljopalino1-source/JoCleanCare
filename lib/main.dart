import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'presentation/screens/app_splash_screen.dart';
import 'services/admin_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final options = DefaultFirebaseOptions.currentPlatform;
    if (options.apiKey.contains('YOUR_')) {
      debugPrint('Firebase config platform ini masih placeholder; berjalan dalam mode lokal.');
    } else {
      await Firebase.initializeApp(options: options);
    }
  } catch (e) {
    debugPrint('Firebase belum terhubung atau config belum dipasang: $e');
  }
  unawaited(AdminRepository().startRealtimeSync());
  runApp(const JoCleanCareApp());
}

class JoCleanCareApp extends StatelessWidget {
  const JoCleanCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'JoCleanCare',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AppSplashScreen(),
    );
  }
}
