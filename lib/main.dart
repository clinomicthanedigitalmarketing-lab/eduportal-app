import 'package:flutter/material.dart';

import 'api.dart';
import 'config.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EduPortalApp());
}

class EduPortalApp extends StatelessWidget {
  const EduPortalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EduPortal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: kNavy, primary: kNavy, secondary: kGold),
        scaffoldBackgroundColor: kBg,
        appBarTheme: const AppBarTheme(backgroundColor: kNavy, foregroundColor: Colors.white, elevation: 0),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}

/// Checks the saved login and opens Home or Login
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    Widget next = const LoginScreen();
    if (await Api.token() != null) {
      try {
        await Api.me();
        next = const HomeScreen();
      } on ApiException catch (e) {
        // offline: still open home, it shows a retry button
        if (e.status != 401) next = const HomeScreen();
      }
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => next));
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: kNavy,
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.school_rounded, color: Colors.white, size: 72),
          SizedBox(height: 12),
          Text('EduPortal', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
          SizedBox(height: 24),
          CircularProgressIndicator(color: kGold),
        ]),
      ),
    );
  }
}
