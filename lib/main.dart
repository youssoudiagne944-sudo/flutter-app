import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'config/router.dart';

void main() {
  runApp(const AffyliateApp());
}

class AffyliateApp extends StatelessWidget {
  const AffyliateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Affyliate',
      debugShowCheckedModeBanner: false,
      routerConfig: appRouter,
      theme: ThemeData(
        useMaterial3: true,
        // Font principale dell'app, cambiare qui per aggiornarlo ovunque
        textTheme: GoogleFonts.interTextTheme(),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C5CE7),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F5F7),
      ),
    );
  }
}
