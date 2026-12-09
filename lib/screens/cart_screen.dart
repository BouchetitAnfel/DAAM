import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/cart_item.dart';
import '../providers/cart_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/format.dart';
import '../utils/traductions.dart';
import '../widgets/confirm_dialog.dart';
import 'catalog_screen.dart' show categorieDe, imageCategorie;
import 'login_screen.dart' show turquoise;

/// Le panier : + / −, supprimer, total et bouton "Commander".
class CartScreen extends ConsumerStatefulWidget {
  /// Appelé après une commande réussie (pour aller à l'onglet Commandes).
  final VoidCallback onOrdered;

  /// Flèche retour -> onglet Catalogue
  final VoidCallback? onRetour;

  const CartScreen({super.key, required this.onOrdered, this.onRetour});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  bool loading = false;

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  // Même logique qu'avant : confirmation, envoi au serveur, onglet Commandes
  Future<void> order() async {
    final langue = ref.read(langueProvider);
    final total = cartTotal(ref.read(cartProvider));
    final ok = await showConfirmDialog(context, tr(langue, 'commander'),
        '${tr(langue, 'confirmerCommande')} ${formatPrice(total)} ?',
        icone: Icons.shopping_cart_checkout);
    if (!ok) return;

    setState(() => loading = true);
    try {
      final orderId = await ref.read(cartProvider.notifier).order();
      showMessage('${tr(langue, 'commandeN')}$orderId ${tr(langue, 'enregistree')}');
      widget.onOrdered();
    } catch (e) {
      showMessage(e.toString()); // ex. "stock insuffisant" envoyé par le serveur
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final langue = ref.watch(langueProvider);
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final couleurCarte = sombre ? const Color(0xFF263238) : Colors.white;
    const livraison = 0.0; // pas de frais de livraison dans l'app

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
                  const Spacer(),
                  // Vider le panier
                  boutonRond(
                    Icons.delete_outline,
                    (cart.isEmpty || loading)
                        ? null
                        : ref.read(cartProvider.notifier).clear,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                tr(langue, 'panier'),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold),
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
              child: cart.isEmpty
                  // Panier vide
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.shopping_cart_outlined,
                              size: 70, color: Colors.grey),
                          const SizedBox(height: 10),
                          Text(tr(langue, 'panierVide')),
                        ],
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        // ----- Les produits -----
                        for (final item in cart)
                          carteProduit(item, langue, couleurCarte),

                        const Divider(height: 24),

                        // ----- Sous-total, livraison, total -----
                        Text(
                            '${tr(langue, 'sousTotal')} : ${formatPrice(cartTotal(cart))}',
                            style: const TextStyle(fontSize: 16)),
                        const SizedBox(height: 8),
                        Text(
                            '${tr(langue, 'livraison')} : ${formatPrice(livraison)}',
                            style: const TextStyle(fontSize: 16)),
                        const SizedBox(height: 10),
                        Text(
                          '${tr(langue, 'total')} : ${formatPrice(cartTotal(cart) + livraison)}',
                          style: const TextStyle(
                              color: turquoise,
                              fontSize: 22,
                              fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 20),

                        // ----- Bouton Commander en dégradé -----
                        GestureDetector(
                          onTap: loading ? null : order,
                          child: Container(
                            height: 54,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                  colors: [turquoise, Color(0xFF80CBC4)]),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: loading
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 3),
                                  )
                                : Text(
                                    tr(langue, 'commander'),
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold),
                                  ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }

  // Bouton rond blanc transparent (null = désactivé)
  Widget boutonRond(IconData icone, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: const BoxDecoration(
            color: Colors.white24, shape: BoxShape.circle),
        child: Icon(icone,
            color: onTap == null ? Colors.white54 : Colors.white),
      ),
    );
  }

  // Bouton rond avec un contour turquoise (− et +)
  Widget boutonQuantite(IconData icone, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: turquoise, width: 1.5),
        ),
        child: Icon(icone, color: turquoise, size: 20),
      ),
    );
  }

  // Une carte produit du panier
  Widget carteProduit(CartItem item, String langue, Color couleurCarte) {
    final product = item.product;
    final cartNotifier = ref.read(cartProvider.notifier);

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
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image de la catégorie (ou icône)
              Container(
                width: 70,
                height: 70,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2F1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: imageCategorie(categorieDe(product), 36),
              ),
              const SizedBox(width: 12),
              // Nom + description
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    if (product.description.isNotEmpty)
                      Text(product.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Prix de la ligne (quantité x prix)
              Text(formatPrice(item.subtotal),
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          // − quantité +       poubelle
          Row(
            children: [
              const SizedBox(width: 82), // aligné sous le nom
              boutonQuantite(Icons.remove, () => cartNotifier.decrease(product)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text('${item.quantity}',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              boutonQuantite(Icons.add, () {
                if (!cartNotifier.add(product)) {
                  showMessage(tr(langue, 'stockMax'));
                }
              }),
              const Spacer(),
              IconButton(
                tooltip: tr(langue, 'supprimer'),
                icon: const Icon(Icons.delete_outline, color: Colors.grey),
                onPressed: () => cartNotifier.remove(product),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
