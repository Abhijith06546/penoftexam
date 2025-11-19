import 'package:flutter/material.dart';
import 'package:penoft_assignment/screens/splash_screen.dart';
import 'package:penoft_assignment/services/auth_check.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Educatory',
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
        scaffoldBackgroundColor: Colors.white,
      ),
      debugShowCheckedModeBanner: false,
      home: const SplashScreen(), // Changed from SplashScreen
    );
  }
}