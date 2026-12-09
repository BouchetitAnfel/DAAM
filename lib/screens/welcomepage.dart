import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

// Page Welcome : affiche l'animation, puis va au Login après 3 secondes.
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  @override
  void initState() {
    super.initState();
    // Après 3 secondes, on remplace Welcome par la page Login
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/login');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Largeur de l'écran : l'animation prend 85 % de la largeur
    final largeur = MediaQuery.of(context).size.width;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        // Fond blanc vers turquoise très clair
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Color(0xFFE0F7F4)],
          ),
        ),
        child: Center(
          child: Lottie.asset(
            'assets/welcom.json.json',
            width: largeur * 0.85,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}
