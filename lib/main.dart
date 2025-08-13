import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';
import 'screens/login_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      // Paksa selalu ke splash screen dengan navigatorKey
      navigatorKey: GlobalKey<NavigatorState>(),
      home: const AppRoot(), // Wrapper untuk force reset
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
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
      // Clear semua route yang mungkin tersisa dari hot reload
      Navigator.of(context).popUntil((route) => route.isFirst);
    });
  }

  @override
  Widget build(BuildContext context) {
    return const SplashScreen();
  }
}