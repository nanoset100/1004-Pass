import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../screens/splash_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/purchase/select_pass_screen.dart';
import '../screens/purchase/payment_screen.dart';
import '../screens/my_pass/my_passes_screen.dart';
import '../screens/my_pass/qr_screen.dart';
import '../models/pass.dart';

final router = GoRouter(
  initialLocation: '/',
  redirect: (context, state) {
    final loggedIn = FirebaseAuth.instance.currentUser != null;
    final isAuthRoute = state.matchedLocation == '/login';
    if (!loggedIn && !isAuthRoute && state.matchedLocation != '/') return '/login';
    return null;
  },
  routes: [
    GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
    GoRoute(path: '/select-pass', builder: (context, state) => const SelectPassScreen()),
    GoRoute(
      path: '/payment',
      builder: (context, state) {
        final passTypeId = state.extra as String;
        return PaymentScreen(passTypeId: passTypeId);
      },
    ),
    GoRoute(path: '/my-passes', builder: (context, state) => const MyPassesScreen()),
    GoRoute(
      path: '/qr',
      builder: (context, state) {
        final pass = state.extra as Pass;
        return QrScreen(pass: pass);
      },
    ),
  ],
);
