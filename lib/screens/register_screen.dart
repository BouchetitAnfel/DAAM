import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/auth_provider.dart';

// Couleurs de cette page
const _turquoise = Color(0xFF26A69A);
const _vert = Color(0xFF2ECC8F);
const _texteFonce = Color(0xFF0D2B3E);

/// Écran d'inscription (client ou pharmacien).
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  String role = 'client';
  bool loading = false;
  bool cacherMotDePasse = true; // pour le bouton "œil"
  String? error;

  // ----- Logique d'inscription (inchangée) -----
  Future<void> register() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (name.isEmpty || email.isEmpty || password.length < 4) {
      setState(() => error =
          'Remplis tous les champs (mot de passe : 4 caractères minimum).');
      return;
    }

    setState(() {
      loading = true;
      error = null;
    });

    try {
      await ref
          .read(authProvider.notifier)
          .register(name, email, password, role);
      // Inscription réussie : on retourne à '/', main.dart affiche l'accueil.
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
      }
    } catch (e) {
      setState(() => error = e.toString());
    }

    if (mounted) setState(() => loading = false);
  }

  // Style commun à tous les champs : arrondi, blanc, avec une icône
  InputDecoration champ(String texte, IconData icone, {Widget? suffixe}) {
    return InputDecoration(
      hintText: texte,
      prefixIcon: Icon(icone, color: Colors.grey[700]),
      suffixIcon: suffixe,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(30),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(30),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(30),
        borderSide: const BorderSide(color: _turquoise, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        // Fond dégradé turquoise clair -> blanc
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFCDEFE6), Color(0xFFF4FBF9)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          // SingleChildScrollView : la page défile quand le clavier s'ouvre,
          // donc pas de "BOTTOM OVERFLOWED"
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ----- Bouton retour + logo -----
                Row(
                  children: [
                    // Bouton retour rond et blanc
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back, color: _texteFonce),
                        onPressed: () => Navigator.maybePop(context),
                      ),
                    ),
                    const SizedBox(width: 24),
                    // Logo : croix + nom de l'app
                    const Icon(Icons.local_hospital, color: _turquoise, size: 40),
                    const SizedBox(width: 8),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pharmacy Store',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: _texteFonce,
                          ),
                        ),
                        Text(
                          'Votre pharmacie connectée',
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 36),

                // ----- Titre -----
                const Text(
                  'Créer un compte',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: _texteFonce,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Créez votre compte pour commencer.',
                  style: TextStyle(fontSize: 16, color: Colors.black87),
                ),
                const SizedBox(height: 36),

                // ----- Champs -----
                TextField(
                  controller: nameController,
                  decoration: champ('Nom complet', Icons.person_outline),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: champ('Adresse e-mail', Icons.mail_outline),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: passwordController,
                  obscureText: cacherMotDePasse,
                  decoration: champ(
                    'Mot de passe',
                    Icons.lock_outline,
                    // Bouton "œil" pour voir / cacher le mot de passe
                    suffixe: IconButton(
                      icon: Icon(
                        cacherMotDePasse
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: Colors.grey[700],
                      ),
                      onPressed: () => setState(
                          () => cacherMotDePasse = !cacherMotDePasse),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ----- Choix du rôle : client ou pharmacien -----
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.badge_outlined, color: Colors.grey[700]),
                      const SizedBox(width: 12),
                      const Text('Je suis :'),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButton<String>(
                          value: role,
                          isExpanded: true,
                          underline: const SizedBox(),
                          items: const [
                            DropdownMenuItem(
                                value: 'client', child: Text('Client')),
                            DropdownMenuItem(
                                value: 'pharmacist', child: Text('Pharmacien')),
                          ],
                          onChanged: (value) => setState(() => role = value!),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Message d'erreur
                if (error != null)
                  Text(error!, style: const TextStyle(color: Colors.red)),
                const SizedBox(height: 32),

                // ----- Bouton "Créer mon compte" en dégradé -----
                Container(
                  width: double.infinity,
                  height: 58,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_turquoise, _vert],
                    ),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: _turquoise.withOpacity(0.4),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: loading ? null : register,
                    style: ElevatedButton.styleFrom(
                      // transparent pour laisser voir le dégradé
                      backgroundColor: Colors.transparent,
                      disabledBackgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Créer mon compte',
                                style: TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.bold),
                              ),
                              SizedBox(width: 10),
                              Icon(Icons.arrow_forward),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 20),

                // ----- Lien "Déjà inscrit ? Se connecter" -----
                Center(
                  child: GestureDetector(
                    onTap: () => Navigator.maybePop(context),
                    child: const Text.rich(
                      TextSpan(
                        text: 'Déjà inscrit ? ',
                        style: TextStyle(fontSize: 15, color: Colors.black87),
                        children: [
                          TextSpan(
                            text: 'Se connecter',
                            style: TextStyle(
                              color: _turquoise,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
