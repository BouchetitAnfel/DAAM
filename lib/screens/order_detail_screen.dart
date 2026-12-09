import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/order.dart';
import '../providers/catalog_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/format.dart';
import '../utils/traductions.dart';
import 'catalog_screen.dart' show categorieDuTexte, imageCategorie;
import 'login_screen.dart' show turquoise;
import 'orders_screen.dart' show dateEtHeure, groupe, suivi, texteStatut, etape;

/// Détail d'une commande : suivi, articles (image en grand), récapitulatif.
class OrderDetailScreen extends ConsumerWidget {
  final Order order;

  const OrderDetailScreen({super.key, required this.order});

  // La commande ne renvoie pas la description : on la cherche dans le
  // catalogue déjà chargé (même nom). Sinon : pas de description.
  String description(WidgetRef ref, String nom) {
    final produits = ref.read(catalogProvider).value ?? [];
    for (final p in produits) {
      if (p.name == nom) return p.description;
    }
    return '';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final langue = ref.watch(langueProvider);
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final couleurCarte = sombre ? const Color(0xFF263238) : Colors.white;

    return Scaffold(
      body: Column(
        children: [
          // ================= EN-TÊTE TURQUOISE =================
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
                16, MediaQuery.of(context).padding.top + 12, 16, 44),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: sombre
                    ? [const Color(0xFF00695C), const Color(0xFF004D40)]
                    : [turquoise, const Color(0xFF80CBC4)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Bouton retour
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                        color: Colors.white24, shape: BoxShape.circle),
                    child: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '${tr(langue, 'commandeN')}${order.id}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                // Date + badge statut (Wrap : passe à la ligne si pas de place)
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(dateEtHeure(order.date),
                        style: const TextStyle(color: Colors.white)),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        texteStatut(order, langue),
                        style: const TextStyle(
                            color: turquoise, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ================= PARTIE ARRONDIE =================
          Expanded(
            child: Transform.translate(
              offset: const Offset(0, -24),
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                ),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // ----- 1. Suivi (seulement si la commande est en cours) -----
                    if (groupe(order) == 0)
                      carte(couleurCarte, tr(langue, 'suiviCommande'), [
                        suivi(etape(order), langue),
                      ]),

                    // ----- 2. Articles commandés : image en grand au milieu -----
                    carte(
                      couleurCarte,
                      order.items.length > 1
                          ? tr(langue, 'articlesCommandes')
                          : tr(langue, 'articleCommande'),
                      [
                        for (final item in order.items)
                          article(ref, item, langue, sombre),
                      ],
                    ),

                    // ----- 3. Récapitulatif -----
                    carte(couleurCarte, tr(langue, 'recapitulatif'), [
                      for (final item in order.items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text('${item.quantity} x ${item.name}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis),
                              ),
                              Text(formatPrice(item.subtotal)),
                            ],
                          ),
                        ),
                      const Divider(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              tr(langue, 'total'),
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                          ),
                          Text(
                            formatPrice(order.totalPrice),
                            style: const TextStyle(
                                color: turquoise,
                                fontSize: 18,
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ]),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Carte blanche arrondie avec un titre
  Widget carte(Color couleur, String titre, List<Widget> enfants) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: couleur,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titre,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ...enfants,
        ],
      ),
    );
  }

  // Un article : grande image centrée, puis nom, description et prix dessous
  Widget article(WidgetRef ref, OrderItem item, String langue, bool sombre) {
    final desc = description(ref, item.name);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          // Grande image (image de la catégorie, ou icône)
          Container(
            width: double.infinity,
            height: 180,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: sombre ? Colors.white10 : const Color(0xFFE0F2F1),
              borderRadius: BorderRadius.circular(18),
            ),
            child: imageCategorie(categorieDuTexte('${item.name} $desc'), 90),
          ),
          const SizedBox(height: 12),
          Text(
            item.name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          if (desc.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(desc,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey)),
          ],
          const SizedBox(height: 8),
          Text(
            '${tr(langue, 'quantite')} : ${item.quantity} • ${formatPrice(item.unitPrice)}',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            formatPrice(item.subtotal),
            style: const TextStyle(
                color: turquoise, fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
