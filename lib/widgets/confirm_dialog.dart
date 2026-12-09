import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/traductions.dart';

/// Fenêtre de confirmation arrondie, aux couleurs de l'utilisateur :
/// turquoise pour le client, bleu pour le pharmacien.
/// Renvoie true si on appuie sur "Confirmer".
Future<bool> showConfirmDialog(
    BuildContext context, String title, String message,
    {IconData icone = Icons.help_outline_rounded}) async {
  // On lit la langue et le rôle sans "ref" (fonction simple)
  final container = ProviderScope.containerOf(context);
  final langue = container.read(langueProvider);
  final pharmacien = container.read(authProvider)?.isPharmacist ?? false;

  final couleur = pharmacien ? const Color(0xFF1565C0) : const Color(0xFF26A69A);
  final couleurClaire =
      pharmacien ? const Color(0xFF42A5F5) : const Color(0xFF80CBC4);
  final sombre = Theme.of(context).brightness == Brightness.dark;

  final result = await showDialog<bool>(
    context: context,
    builder: (context) {
      return Dialog(
        backgroundColor: sombre ? const Color(0xFF263238) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min, // la fenêtre prend juste la place utile
            children: [
              // Icône dans un rond de couleur claire
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: couleur.withAlpha(35),
                  shape: BoxShape.circle,
                ),
                child: Icon(icone, color: couleur, size: 34),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              Row(
                children: [
                  // Annuler : contour de couleur
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: couleur,
                        side: BorderSide(color: couleur, width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(tr(langue, 'annuler')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Confirmer : dégradé
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context, true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient:
                              LinearGradient(colors: [couleur, couleurClaire]),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          tr(langue, 'confirmer'),
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return result == true;
}
