import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/order.dart';
import '../providers/auth_provider.dart';
import '../providers/orders_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/format.dart';
import '../utils/traductions.dart';
import '../widgets/error_view.dart';
import 'catalog_screen.dart' show categorieDuTexte, imageCategorie;
import 'login_screen.dart' show turquoise;

/// Historique des commandes du client, avec 3 onglets :
/// En cours / Livrées / Annulées.
class OrdersScreen extends ConsumerStatefulWidget {
  // Flèche retour -> onglet Catalogue
  final VoidCallback? onRetour;

  const OrdersScreen({super.key, this.onRetour});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  int filtre = 0; // 0 = En cours, 1 = Livrées, 2 = Annulées

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(ordersProvider);
    final langue = ref.watch(langueProvider);
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final couleurCarte = sombre ? const Color(0xFF263238) : Colors.white;

    return Column(
      children: [
        // ================= EN-TÊTE TURQUOISE =================
        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(
              16, MediaQuery.of(context).padding.top + 12, 16, 40),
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
              Row(
                children: [
                  boutonRond(Icons.arrow_back, widget.onRetour),
                  const Spacer(), // pousse le bouton suivant à droite
                  boutonRond(Icons.logout,
                      () => ref.read(authProvider.notifier).logout()),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                tr(langue, 'commandes'),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),

        // ================= PARTIE BLANCHE ARRONDIE =================
        // Transform.translate : on remonte un peu la partie blanche
        // pour qu'elle recouvre le bas de l'en-tête (effet arrondi).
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
              // .when : 3 cas -> chargement, erreur, données
              child: orders.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => ErrorView(
                  message: e.toString(),
                  onRetry: () => ref.invalidate(ordersProvider),
                ),
                data: (list) {
                  // On range les commandes dans les 3 groupes
                  final enCours = [for (final o in list) if (groupe(o) == 0) o];
                  final livrees = [for (final o in list) if (groupe(o) == 1) o];
                  final annulees = [for (final o in list) if (groupe(o) == 2) o];
                  final affichees = [enCours, livrees, annulees][filtre];

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    children: [
                      // ----- Les 3 onglets avec le nombre de commandes -----
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: couleurCarte,
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: Colors.black12),
                        ),
                        child: Row(
                          children: [
                            onglet(0, '${tr(langue, 'enCours')} (${enCours.length})'),
                            onglet(1, '${tr(langue, 'livrees')} (${livrees.length})'),
                            onglet(2, '${tr(langue, 'annulees')} (${annulees.length})'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ----- Les commandes -----
                      if (affichees.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(40),
                          child: Column(
                            children: [
                              const Icon(Icons.receipt_long,
                                  size: 60, color: Colors.grey),
                              const SizedBox(height: 10),
                              Text(tr(langue, 'aucuneCommande'),
                                  textAlign: TextAlign.center),
                            ],
                          ),
                        ),
                      for (final order in affichees)
                        carteCommande(order, langue, couleurCarte, sombre),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ----- Petits morceaux de l'écran -----

  Widget boutonRond(IconData icone, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: const BoxDecoration(
          color: Colors.white24,
          shape: BoxShape.circle,
        ),
        child: Icon(icone, color: Colors.white),
      ),
    );
  }

  // Un onglet (En cours / Livrées / Annulées) : turquoise s'il est choisi
  Widget onglet(int index, String texte) {
    final choisi = filtre == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => filtre = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: choisi ? turquoise : Colors.transparent,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Text(
            texte,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: choisi ? Colors.white : null,
              fontWeight: choisi ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  // Une carte commande
  Widget carteCommande(
      Order order, String langue, Color couleurCarte, bool sombre) {
    final g = groupe(order);
    // Couleur du badge : vert (en cours / livrée), orange (annulée)
    final couleurBadge = g == 2 ? Colors.orange[800]! : turquoise;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: couleurCarte,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- N° + badge statut ---
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${tr(langue, 'commandeN')}${order.id}',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(dateEtHeure(order.date),
                        style: const TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: couleurBadge.withAlpha(40),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    texteStatut(order, langue),
                    style: TextStyle(
                        color: couleurBadge,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // --- Produits + total, dans un cadre gris clair ---
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: sombre ? Colors.white10 : const Color(0xFFF5F7F8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final item in order.items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        // Image de la catégorie du produit (ou icône)
                        Container(
                          width: 54,
                          height: 54,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0F2F1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: imageCategorie(categorieDuTexte(item.name), 30),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                              Text(
                                '${tr(langue, 'quantite')} : ${item.quantity} • ${formatPrice(item.unitPrice)}',
                                style: const TextStyle(
                                    fontSize: 13, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                Text(
                  '${tr(langue, 'total')} : ${formatPrice(order.totalPrice)}',
                  style: const TextStyle(
                      color: turquoise,
                      fontSize: 16,
                      fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),

          // --- Suivi en 3 étapes (seulement pour les commandes en cours) ---
          if (g == 0) ...[
            const SizedBox(height: 14),
            suivi(etape(order), langue),
          ],
          const SizedBox(height: 10),

          // --- Bouton Détails ---
          SizedBox(
            width: double.infinity,
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: turquoise,
                backgroundColor: turquoise.withAlpha(30),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () =>
                  Navigator.pushNamed(context, '/commande', arguments: order),
              child: Text(tr(langue, 'details'),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

// ===== Fonctions utilisées aussi par la page Détail de commande =====

// ----- Statut de la commande -----
// Le serveur met 'confirmed' par défaut. On prévoit aussi les autres
// statuts possibles, au cas où le backend les ajoute plus tard.

// 0 = en cours, 1 = livrée, 2 = annulée
int groupe(Order order) {
  final s = order.status.toLowerCase();
  if (s.contains('deliver') && !s.contains('delivering')) return 1;
  if (s.contains('livr') && !s.contains('cours')) return 1;
  if (s.contains('cancel') || s.contains('annul')) return 2;
  return 0;
}

// Étape du suivi : 1 = confirmée, 2 = préparée, 3 = en livraison
int etape(Order order) {
  final s = order.status.toLowerCase();
  if (s.contains('delivering') || s.contains('shipp') || s.contains('cours')) {
    return 3;
  }
  if (s.contains('prepar')) return 2;
  return 1;
}

// Texte du badge de statut
String texteStatut(Order order, String langue) {
  if (groupe(order) == 1) return tr(langue, 'statutLivree');
  if (groupe(order) == 2) return tr(langue, 'statutAnnulee');
  return [
    tr(langue, 'statutConfirmee'),
    tr(langue, 'statutPreparee'),
    tr(langue, 'statutLivraison'),
  ][etape(order) - 1];
}

// Date + heure : "09/12/2026 • 10:34"
String dateEtHeure(String texte) {
  final date = DateTime.tryParse(texte);
  if (date == null) return '-';
  final d = date.toLocal();
  final minutes = d.minute.toString().padLeft(2, '0');
  return '${formatDate(texte)} • ${d.hour}:$minutes';
}

// Les 3 ronds du suivi reliés par des traits
Widget suivi(int etapeActuelle, String langue) {
  final noms = [
    tr(langue, 'statutConfirmee'),
    tr(langue, 'statutPreparee'),
    tr(langue, 'statutLivraison'),
  ];
  return Column(
    children: [
      Row(
        children: [
          rondEtape(1, etapeActuelle),
          trait(etapeActuelle >= 2),
          rondEtape(2, etapeActuelle),
          trait(etapeActuelle >= 3),
          rondEtape(3, etapeActuelle),
        ],
      ),
      const SizedBox(height: 4),
      Row(
        children: [
          for (int i = 0; i < 3; i++)
            Expanded(
              child: Text(
                noms[i],
                maxLines: 2,
                textAlign: i == 0
                    ? TextAlign.start
                    : (i == 1 ? TextAlign.center : TextAlign.end),
                style: TextStyle(
                  fontSize: 12,
                  color: i + 1 <= etapeActuelle ? turquoise : Colors.grey,
                  fontWeight: i + 1 == etapeActuelle
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            ),
        ],
      ),
    ],
  );
}

Widget rondEtape(int numero, int etapeActuelle) {
  final fait = numero <= etapeActuelle;
  return Container(
    width: 22,
    height: 22,
    decoration: BoxDecoration(
      color: fait ? turquoise : Colors.grey[300],
      shape: BoxShape.circle,
    ),
    child: fait && numero < etapeActuelle
        ? const Icon(Icons.check, size: 14, color: Colors.white)
        : null,
  );
}

Widget trait(bool fait) {
  return Expanded(
    child: Container(
      height: 3,
      color: fait ? turquoise : Colors.grey[300],
    ),
  );
}
