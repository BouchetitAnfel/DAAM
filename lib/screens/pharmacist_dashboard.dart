import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/product.dart';
import '../providers/auth_provider.dart';
import '../providers/orders_provider.dart';
import '../providers/products_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/format.dart';
import '../utils/traductions.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/error_view.dart';
import 'catalog_screen.dart' show categorieDe, imageCategorie;
import 'login_screen.dart' show bleuMedical;
import 'orders_screen.dart' show dateEtHeure;

/// Accueil du pharmacien, en bleu médical.
/// Barre du bas : Stock / Inventaire, Commandes reçues, Profil, Paramètres.
class PharmacistDashboard extends ConsumerStatefulWidget {
  const PharmacistDashboard({super.key});

  @override
  ConsumerState<PharmacistDashboard> createState() =>
      _PharmacistDashboardState();
}

class _PharmacistDashboardState extends ConsumerState<PharmacistDashboard> {
  int tab = 0; // 0 = Stock, 1 = Commandes reçues
  String recherche = ''; // texte tapé dans la recherche du stock

  // Bleu clair pour le dégradé
  static const bleuClair = Color(0xFF42A5F5);

  void openForm(Product? product) {
    Navigator.pushNamed(context, '/produit-form', arguments: product);
  }

  Future<void> deleteProduct(Product product) async {
    final langue = ref.read(langueProvider);
    final ok = await showConfirmDialog(context, tr(langue, 'supprimer'),
        '${tr(langue, 'supprimer')} « ${product.name} » ?',
        icone: Icons.delete_outline);
    if (!ok) return;

    try {
      await ref.read(productsProvider.notifier).remove(product.id!);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final langue = ref.watch(langueProvider);
    final sombre = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Column(
        children: [
          enTete(langue, sombre),
          Expanded(
            child: tab == 0 ? pageStock(langue, sombre) : pageCommandes(langue, sombre),
          ),
        ],
      ),
      // Bouton "Nouveau produit" (seulement sur l'onglet Stock)
      floatingActionButton: tab == 0
          ? FloatingActionButton.extended(
              onPressed: () => openForm(null),
              backgroundColor: bleuMedical,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: Text(tr(langue, 'nouveauProduit')),
            )
          : null,
      // Barre du bas flottante (4 boutons). L'onglet choisi devient une
      // pilule bleue avec l'icône + le texte ; les autres : icône seule.
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: sombre ? const Color(0xFF1E2A33) : Colors.white,
            borderRadius: BorderRadius.circular(32),
            // Ombre bleutée
            boxShadow: [
              BoxShadow(
                color: bleuMedical.withAlpha(60),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              boutonBarre(0, Icons.inventory_2_rounded, tr(langue, 'inventaire')),
              boutonBarre(1, Icons.assignment_rounded, tr(langue, 'commandesRecues')),
              // Profil et Paramètres : ouvrent leur page (en bleu)
              boutonBarre(2, Icons.account_circle_rounded, tr(langue, 'profil')),
              boutonBarre(3, Icons.settings_rounded, tr(langue, 'parametres')),
            ],
          ),
        ),
      ),
    );
  }

  // ================= EN-TÊTE BLEU =================
  Widget enTete(String langue, bool sombre) {
    final user = ref.watch(authProvider)!;
    // Les chiffres du résumé (calculés avec la liste des produits)
    final list = ref.watch(productsProvider).value ?? [];
    int articles = 0;
    int ruptures = 0;
    for (final p in list) {
      articles += p.quantity;
      if (p.quantity == 0) ruptures++;
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          16, MediaQuery.of(context).padding.top + 16, 16, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: sombre
              ? [const Color(0xFF0D47A1), const Color(0xFF1565C0)]
              : [bleuMedical, bleuClair],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      // Carte transparente à l'intérieur de l'en-tête
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(30),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white38),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${tr(langue, 'stock')} - ${user.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.badge_outlined,
                              color: Colors.white70, size: 16),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              tr(langue, 'gestionnaire'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                boutonRond(Icons.person, () => Navigator.pushNamed(context, '/profil')),
                boutonRond(Icons.settings,
                    () => Navigator.pushNamed(context, '/parametres')),
                boutonRond(Icons.refresh, () {
                  ref.read(productsProvider.notifier).refresh();
                  ref.invalidate(ordersProvider);
                }),
                boutonRond(
                    Icons.logout, () => ref.read(authProvider.notifier).logout()),
              ],
            ),
            const Divider(color: Colors.white38, height: 20),
            // Résumé : "3 produits • 209 articles en stock • 1 en rupture"
            Text(
              '${list.length} ${tr(langue, 'produitsMot')} • $articles ${tr(langue, 'articlesEnStock')} • $ruptures ${tr(langue, 'enRupture')}',
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  // ================= ONGLET 1 : STOCK =================
  Widget pageStock(String langue, bool sombre) {
    final products = ref.watch(productsProvider);
    final couleurCarte = sombre ? const Color(0xFF263238) : Colors.white;

    return products.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorView(
        message: e.toString(),
        onRetry: () => ref.read(productsProvider.notifier).refresh(),
      ),
      data: (tous) {
        // On garde les produits dont le nom contient le texte recherché
        final list = [
          for (final p in tous)
            if (p.name.toLowerCase().contains(recherche.toLowerCase())) p
        ];

        return ListView(
          // en bas : de la place pour le bouton "Nouveau produit"
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
          children: [
            // ----- Recherche -----
            Container(
              decoration: BoxDecoration(
                color: couleurCarte,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
                ],
              ),
              child: TextField(
                onChanged: (texte) => setState(() => recherche = texte),
                decoration: InputDecoration(
                  hintText: tr(langue, 'rechercherStock'),
                  prefixIcon: const Icon(Icons.search),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 16),

            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.all(30),
                child: Center(child: Text(tr(langue, 'aucunProduitStock'))),
              ),

            // ----- Les produits -----
            for (final product in list) carteProduit(product, langue, couleurCarte),
          ],
        );
      },
    );
  }

  Widget carteProduit(Product product, String langue, Color couleurCarte) {
    final enStock = product.quantity > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: couleurCarte,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          // Image de la catégorie (ou icône)
          Container(
            width: 64,
            height: 64,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFE3F2FD),
              borderRadius: BorderRadius.circular(14),
            ),
            child: imageCategorie(categorieDe(product), 34),
          ),
          const SizedBox(width: 12),
          // Nom, prix, stock, badge
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(
                  '${formatPrice(product.price)} • ${tr(langue, 'stock')} : ${product.quantity} ${tr(langue, 'unites')}',
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: enStock ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    enStock ? tr(langue, 'enStock') : tr(langue, 'rupture'),
                    style: TextStyle(
                      fontSize: 12,
                      color: enStock ? Colors.green[800] : Colors.orange[900],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Modifier (bleu) et supprimer (rouge)
          boutonAction(Icons.edit, bleuMedical, Colors.white, () => openForm(product)),
          const SizedBox(width: 8),
          boutonAction(Icons.delete, const Color(0xFFFFCDD2), Colors.red,
              () => deleteProduct(product)),
        ],
      ),
    );
  }

  // ================= ONGLET 2 : COMMANDES REÇUES =================
  // Utilise GET /api/orders (la même route que le client).
  Widget pageCommandes(String langue, bool sombre) {
    final orders = ref.watch(ordersProvider);
    final couleurCarte = sombre ? const Color(0xFF263238) : Colors.white;

    return orders.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorView(
        message: e.toString(),
        onRetry: () => ref.invalidate(ordersProvider),
      ),
      data: (list) {
        if (list.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(30),
              child: Text(tr(langue, 'aucuneCommandeRecue'),
                  textAlign: TextAlign.center),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final order in list)
              GestureDetector(
                onTap: () =>
                    Navigator.pushNamed(context, '/commande', arguments: order),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: couleurCarte,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.receipt_long, color: bleuMedical, size: 32),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${tr(langue, 'commandeN')}${order.id}',
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold)),
                            Text(dateEtHeure(order.date),
                                style: const TextStyle(color: Colors.grey)),
                          ],
                        ),
                      ),
                      Text(formatPrice(order.totalPrice),
                          style: const TextStyle(
                              color: bleuMedical, fontWeight: FontWeight.bold)),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  // ----- Petits morceaux -----

  Widget boutonRond(IconData icone, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        margin: const EdgeInsets.only(left: 6),
        decoration: BoxDecoration(
          color: Colors.white24,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white38),
        ),
        child: Icon(icone, color: Colors.white, size: 19),
      ),
    );
  }

  Widget boutonAction(
      IconData icone, Color fond, Color couleur, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(color: fond, shape: BoxShape.circle),
        child: Icon(icone, color: couleur, size: 20),
      ),
    );
  }

  // Un bouton de la barre du bas.
  // Choisi : pilule bleue en dégradé, icône + texte blancs (plus large).
  // Pas choisi : juste l'icône grise.
  Widget boutonBarre(int index, IconData icone, String texte) {
    final choisi = tab == index;
    final sombre = Theme.of(context).brightness == Brightness.dark;

    return Expanded(
      flex: choisi ? 3 : 1, // l'onglet choisi prend plus de place
      child: GestureDetector(
        onTap: () {
          if (index == 2) {
            Navigator.pushNamed(context, '/profil');
          } else if (index == 3) {
            Navigator.pushNamed(context, '/parametres');
          } else {
            setState(() => tab = index);
          }
        },
        // AnimatedContainer : le changement de couleur se fait en douceur
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            gradient: choisi
                ? const LinearGradient(colors: [bleuMedical, bleuClair])
                : null,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icone,
                color: choisi
                    ? Colors.white
                    : (sombre ? Colors.white60 : Colors.grey[500]),
              ),
              // Le texte s'affiche seulement sur l'onglet choisi
              if (choisi) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    texte,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
