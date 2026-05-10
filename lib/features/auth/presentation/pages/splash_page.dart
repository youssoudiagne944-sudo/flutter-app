import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Splash iniziale dell'app.
/// Per ora mostra il brand e dopo poco manda l'utente al login.
/// In futuro qui controlleremo se esiste già una sessione salvata.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();

    _goNext();
  }

  Future<void> _goNext() async {
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    // Per ora mandiamo alla registrazione così testiamo la pagina.
    // Quando vuoi partire dal login, cambia in '/login'.
    context.go('/register');
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Affyliate',
                style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12),
              Text('Marketplace B2B2C', style: TextStyle(fontSize: 16)),
              SizedBox(height: 32),
              CircularProgressIndicator(),
            ],
          ),
        ),
      ),
    );
  }
}
