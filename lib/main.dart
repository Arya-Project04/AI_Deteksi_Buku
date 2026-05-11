import 'package:flutter/material.dart';
import 'pages/home_page.dart';
import 'pages/scan_page.dart'; 
import 'pages/about_page.dart'; 

void main() {
  runApp(const GestureApp());
}

class GestureApp extends StatelessWidget {
  const GestureApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "AI Deteksi Buku",
      theme: ThemeData(useMaterial3: true, fontFamily: "Roboto"),
      initialRoute: '/',
      routes: {
        '/': (context) => const HomePage(),
        '/scan': (context) => const ScanPage(),
        '/about': (context) => const AboutPage(),
      },
    );
  }
}