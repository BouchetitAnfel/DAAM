import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// Exercice 06 : les recherches de l'utilisateur, gardées avec
// Flutter Secure Storage (stockage chiffré du téléphone).
class SearchHistory {
  static const storage = FlutterSecureStorage();
  static const cle = 'recherches';

  /// Les dernières recherches (la plus récente en premier).
  static Future<List<String>> lire() async {
    final texte = await storage.read(key: cle);
    if (texte == null) return [];
    return List<String>.from(jsonDecode(texte));
  }

  /// Ajoute une recherche et garde seulement les 5 dernières.
  static Future<void> ajouter(String recherche) async {
    if (recherche.isEmpty) return;
    final liste = await lire();
    liste.remove(recherche); // pas de doublon
    liste.insert(0, recherche);
    final cinq = liste.take(5).toList();
    await storage.write(key: cle, value: jsonEncode(cinq));
  }

  static Future<void> effacer() async {
    await storage.delete(key: cle);
  }
}
