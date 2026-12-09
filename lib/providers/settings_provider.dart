import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Exercice 06 : langue + mode sombre, sauvegardés avec SharedPreferences.

/// SharedPreferences est chargé une seule fois dans main() avant runApp.
late SharedPreferences prefs;

// ----- Langue ('fr' ou 'en') -----
class LangueNotifier extends Notifier<String> {
  @override
  String build() {
    // Au lancement : on relit la langue sauvegardée (français par défaut)
    return prefs.getString('langue') ?? 'fr';
  }

  void changer(String langue) {
    state = langue;
    prefs.setString('langue', langue); // on sauvegarde
  }
}

final langueProvider = NotifierProvider<LangueNotifier, String>(() {
  return LangueNotifier();
});

// ----- Mode sombre (true = sombre, false = clair) -----
class ModeSombreNotifier extends Notifier<bool> {
  @override
  bool build() {
    return prefs.getBool('modeSombre') ?? false;
  }

  void changer(bool sombre) {
    state = sombre;
    prefs.setBool('modeSombre', sombre);
  }
}

final modeSombreProvider = NotifierProvider<ModeSombreNotifier, bool>(() {
  return ModeSombreNotifier();
});
