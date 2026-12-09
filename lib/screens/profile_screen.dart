import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/traductions.dart';
import 'client_home.dart' show barreTurquoise;
import 'login_screen.dart' show bleuMedical, turquoise;

// Exercice 07 : page Profil (infos, photo, adresse sur la carte).
// Le backend n'a pas de route pour modifier le profil, donc c'est une
// démo : tout est gardé sur le téléphone.
//  - nom, email, adresse, photo -> SharedPreferences
//  - mot de passe -> Flutter Secure Storage (plus sûr)
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final nomController = TextEditingController();
  final emailController = TextEditingController();
  final motDePasseController = TextEditingController();
  final storage = const FlutterSecureStorage();

  String adresse = '';
  String photo = ''; // chemin de la photo sur le téléphone
  bool cacherMotDePasse = true;

  // Chaque utilisateur a son propre profil : 'profil_1_nom', 'profil_2_nom'...
  String cle(String champ) {
    final user = ref.read(authProvider)!;
    return 'profil_${user.id}_$champ';
  }

  @override
  void initState() {
    super.initState();
    chargerProfil();
  }

  // Relit le profil sauvegardé
  Future<void> chargerProfil() async {
    final user = ref.read(authProvider)!;
    nomController.text = prefs.getString(cle('nom')) ?? user.name;
    emailController.text = prefs.getString(cle('email')) ?? '';
    motDePasseController.text = await storage.read(key: cle('mdp')) ?? '';
    setState(() {
      adresse = prefs.getString(cle('adresse')) ?? '';
      photo = prefs.getString(cle('photo')) ?? '';
    });
  }

  // Choisir une photo dans la galerie
  Future<void> choisirPhoto() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (image == null) return; // l'utilisateur a annulé
    setState(() => photo = image.path);
  }

  // Ouvrir la carte. Elle renvoie l'adresse choisie.
  Future<void> choisirAdresse() async {
    final resultat = await Navigator.pushNamed(context, '/carte');
    if (resultat != null) {
      setState(() => adresse = resultat as String);
    }
  }

  // Bouton "Enregistrer les modifications"
  Future<void> enregistrer() async {
    await prefs.setString(cle('nom'), nomController.text.trim());
    await prefs.setString(cle('email'), emailController.text.trim());
    await prefs.setString(cle('adresse'), adresse);
    await prefs.setString(cle('photo'), photo);
    await storage.write(key: cle('mdp'), value: motDePasseController.text);

    if (!mounted) return;
    final langue = ref.read(langueProvider);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(tr(langue, 'enregistre'))));
  }

  // Style des champs (le même que la page Login)
  InputDecoration champ(String label, IconData icone) {
    final pharmacien = ref.read(authProvider)?.isPharmacist ?? false;
    final couleur = pharmacien ? bleuMedical : turquoise;
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icone, color: couleur),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: couleur, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final langue = ref.watch(langueProvider);
    // Pharmacien -> bleu, client -> turquoise
    final pharmacien = ref.watch(authProvider)?.isPharmacist ?? false;
    final couleur = pharmacien ? bleuMedical : turquoise;
    final aUnePhoto = photo.isNotEmpty && File(photo).existsSync();

    return Scaffold(
      appBar: barreTurquoise(tr(langue, 'profil'), bleu: pharmacien),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ----- Photo de profil -----
            Center(
              // Cercle turquoise clair autour de la photo
              child: CircleAvatar(
                radius: 64,
                backgroundColor: const Color(0xFFB2DFDB),
                child: CircleAvatar(
                radius: 60,
                backgroundColor: couleur,
                backgroundImage: aUnePhoto ? FileImage(File(photo)) : null,
                child: aUnePhoto
                    ? null
                    : const Icon(Icons.person, size: 60, color: Colors.white),
                ),
              ),
            ),
            TextButton.icon(
              onPressed: choisirPhoto,
              icon: Icon(Icons.photo_library, color: couleur),
              label: Text(tr(langue, 'changerPhoto')),
            ),
            const SizedBox(height: 16),

            // ----- Nom, email, mot de passe -----
            TextField(
              controller: nomController,
              decoration: champ(tr(langue, 'nom'), Icons.person_outline),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: champ(tr(langue, 'email'), Icons.email_outlined),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: motDePasseController,
              obscureText: cacherMotDePasse,
              decoration: champ(tr(langue, 'motDePasse'), Icons.lock_outline)
                  .copyWith(
                suffixIcon: IconButton(
                  icon: Icon(cacherMotDePasse
                      ? Icons.visibility
                      : Icons.visibility_off),
                  onPressed: () =>
                      setState(() => cacherMotDePasse = !cacherMotDePasse),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ----- Adresse -----
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                border: Border.all(color: couleur),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.location_on, color: couleur),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      adresse.isEmpty ? tr(langue, 'aucuneAdresse') : adresse,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: couleur,
                side: BorderSide(color: couleur),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: choisirAdresse,
              icon: const Icon(Icons.map),
              label: Text(tr(langue, 'choisirSurCarte')),
            ),
            const SizedBox(height: 24),

            // ----- Bouton Enregistrer -----
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: enregistrer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: couleur,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(tr(langue, 'enregistrer'),
                    style: const TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              tr(langue, 'demo'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
