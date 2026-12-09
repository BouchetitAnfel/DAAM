import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/settings_provider.dart';
import '../utils/traductions.dart';
import 'client_home.dart' show barreTurquoise;
import '../providers/auth_provider.dart';
import 'login_screen.dart' show bleuMedical, turquoise;


class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final langue = ref.watch(langueProvider);
    final modeSombre = ref.watch(modeSombreProvider);
    // Pharmacien -> bleu, client -> turquoise
    final pharmacien = ref.watch(authProvider)?.isPharmacist ?? false;
    final couleur = pharmacien ? bleuMedical : turquoise;

    return Scaffold(
      appBar: barreTurquoise(tr(langue, 'parametres'), bleu: pharmacien),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ----- Langue (dans une carte arrondie) -----
          carte(context, [
          Text(
            tr(langue, 'langue'),
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold, color: couleur),
          ),
          // Une ligne par langue : on touche la ligne pour choisir
          ListTile(
            title: Text(tr(langue, 'francais')),
            leading: Icon(
              langue == 'fr'
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: couleur,
            ),
            onTap: () => ref.read(langueProvider.notifier).changer('fr'),
          ),
          ListTile(
            title: Text(tr(langue, 'anglais')),
            leading: Icon(
              langue == 'en'
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: couleur,
            ),
            onTap: () => ref.read(langueProvider.notifier).changer('en'),
          ),
          ]),
          const SizedBox(height: 16),

          // ----- Mode sombre -----
          carte(context, [
          SwitchListTile(
            activeColor: couleur,
            title: Text(tr(langue, 'modeSombre')),
            subtitle: Text(tr(langue, 'modeSombreInfo')),
            secondary: Icon(modeSombre ? Icons.dark_mode : Icons.light_mode,
                color: couleur),
            value: modeSombre,
            onChanged: (value) =>
                ref.read(modeSombreProvider.notifier).changer(value),
          ),
          ]),
        ],
      ),
    );
  }

  // Carte blanche arrondie (gris foncé en mode sombre), comme l'accueil
  Widget carte(BuildContext context, List<Widget> enfants) {
    final sombre = Theme.of(context).brightness == Brightness.dark;
    // Card (et pas Container) : les lignes cliquables gardent leur effet
    return Card(
      color: sombre ? const Color(0xFF263238) : Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: enfants,
        ),
      ),
    );
  }
}
