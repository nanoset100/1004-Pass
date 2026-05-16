import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:go_router/go_router.dart';
import 'firebase_options.dart';
import 'core/constants.dart';
import 'screens/login_screen.dart';
import 'screens/scan_screen.dart';
import 'screens/result_screen.dart';
import 'services/validation_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HiveFlutter.init();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const DriverApp());
}

final _router = GoRouter(
  initialLocation: '/',
  redirect: (context, state) {
    final loggedIn = FirebaseAuth.instance.currentUser != null;
    if (!loggedIn && state.matchedLocation != '/') return '/';
    return null;
  },
  routes: [
    GoRoute(path: '/', builder: (_, __) => const DriverLoginScreen()),
    GoRoute(
      path: '/scan/:busRoute/:deviceId',
      builder: (_, state) => ScanScreen(
        busRoute: state.pathParameters['busRoute']!,
        deviceId: state.pathParameters['deviceId']!,
      ),
    ),
    GoRoute(
      path: '/result',
      builder: (_, state) => ResultScreen(result: state.extra as ValidationResult),
    ),
  ],
);

class DriverApp extends StatelessWidget {
  const DriverApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '신안 패스 기사 앱',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
    );
  }
}
