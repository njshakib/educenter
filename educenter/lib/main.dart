import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'anim.dart';
import 'firebase_options.dart';
import 'home_screen.dart';
import 'login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const EduConnectApp());
}

class EduConnectApp extends StatelessWidget {
  const EduConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EduConnect',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // After 3 seconds: go to Home if logged in and verified, else Login
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      final user = FirebaseAuth.instance.currentUser;
      final loggedIn = user != null && user.emailVerified;
      Navigator.pushReplacement(
        context,
        fadeSlideRoute(
          loggedIn
              ? const HomeScreen(selectedClass: 'Class 10')
              : const LoginScreen(),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo: grows from a point with a small bounce
            const Icon(Icons.school, size: 100, color: Colors.white)
                .animate()
                .scaleXY(
                  begin: 0.0,
                  end: 1,
                  duration: 900.ms,
                  curve: Curves.elasticOut,
                )
                .fadeIn(duration: 500.ms),
            const SizedBox(height: 20),
            // App name: slides up while fading in
            const Text(
              'EduConnect',
              style: TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            )
                .animate(delay: 400.ms)
                .fadeIn(duration: 500.ms)
                .slideY(begin: 0.4, end: 0, duration: 500.ms),
            const SizedBox(height: 10),
            // Tagline fades in last
            const Text(
              'Learn Anytime, Anywhere',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ).animate(delay: 800.ms).fadeIn(duration: 500.ms),
          ],
        ),
      ),
    );
  }
}