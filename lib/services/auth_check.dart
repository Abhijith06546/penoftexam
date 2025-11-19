import 'package:flutter/material.dart';
import '../screens/home_screen.dart';
import '../screens/splash_screen.dart';
import '../utils/token_manager.dart';

class AuthCheckScreen extends StatefulWidget {
  const AuthCheckScreen({Key? key}) : super(key: key);

  @override
  State<AuthCheckScreen> createState() => _AuthCheckScreenState();
}

class _AuthCheckScreenState extends State<AuthCheckScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    // Wait a moment for the UI to render
    await Future.delayed(const Duration(milliseconds: 100));

    // Check if user has a token and email (minimum requirement)
    final token = await TokenManager.getToken();
    final email = await TokenManager.getEmail();

    print('=== Auth Check ===');
    print('Token exists: ${token != null}');
    print('Email exists: ${email != null}');
    if (token != null) {
      print('Token (first 30 chars): ${token.substring(0, token.length > 30 ? 30 : token.length)}...');
    }
    if (email != null) {
      print('Email: $email');
    }
    print('==================');

    if (mounted) {
      // User is considered logged in if they have both token and email
      if (token != null && token.isNotEmpty && email != null && email.isNotEmpty) {
        print('✓ User is authenticated - navigating to Home');
        // User is logged in - go to home
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const HomeScreen(),
          ),
        );
      } else {
        print('✗ User is NOT authenticated - navigating to Splash');
        // User is not logged in - go to splash/onboarding
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const SplashScreen(),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show a simple loading indicator while checking
    return const Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: CircularProgressIndicator(
          color: Color(0xFF7C4DFF),
        ),
      ),
    );
  }
}