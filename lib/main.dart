import 'package:flutter/material.dart';
import 'package:silelang/screens/dashboard_screen.dart';
import 'package:silelang/screens/profile_page.dart';
import 'screens/splash_screen.dart';
import 'screens/login_page.dart';

// simpan navigatorKey di global scope
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey, // pakai navigatorKey yang global
      home: const AppRoot(), 
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(), // pastikan nama class huruf besar
        '/dashboard': (context) => const DashboardPage(),
        '/profile': (context) => const ProfilePage(),
      },
    );
  }
}

// Wrapper class untuk memaksa selalu mulai dari splash
class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  @override
  void initState() {
    super.initState();
    // Force clear navigation stack dan mulai dari splash
    WidgetsBinding.instance.addPostFrameCallback((_) {
      navigatorKey.currentState?.popUntil((route) => route.isFirst);
      navigatorKey.currentState?.pushReplacementNamed('/splash');
    });
  }

  @override
  Widget build(BuildContext context) {
    return const SplashScreen();
  }
}
