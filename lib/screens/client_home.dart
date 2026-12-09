import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/cart_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/traductions.dart';
import 'cart_screen.dart';
import 'catalog_screen.dart';
import 'login_screen.dart' show bleuMedical, turquoise;
import 'orders_screen.dart';

// 3 onglets (Catalogue / Panier / Commandes).
class ClientHome extends ConsumerStatefulWidget {
  const ClientHome({super.key});

  @override
  ConsumerState<ClientHome> createState() => _ClientHomeState();
}

class _ClientHomeState extends ConsumerState<ClientHome> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final langue = ref.watch(langueProvider);
    final sombre = Theme.of(context).brightness == Brightness.dark;

    // Les 3 pages, dans l'ordre des onglets
    final pages = [
      // "Commander maintenant" de la bannière -> onglet Panier
      CatalogScreen(onPanier: () => setState(() => tab = 1)),
      CartScreen(
        onOrdered: () => setState(() => tab = 2),
        onRetour: () => setState(() => tab = 0),
      ),
      OrdersScreen(onRetour: () => setState(() => tab = 0)),
    ];

    return Scaffold(
      // Onglet Catalogue : pas d'AppBar (l'en-tête turquoise la remplace).
      // Onglets Panier et Commandes : une AppBar turquoise simple.
      // Chaque page (Catalogue, Panier, Commandes) a son propre en-tête turquoise
      body: pages[tab],
      // Barre du bas flottante et arrondie (4 boutons)
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: sombre ? const Color(0xFF263238) : Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: const [
              BoxShadow(color: Colors.black12, blurRadius: 12, offset: Offset(0, 4)),
            ],
          ),
          child: Row(
            children: [
              boutonBarre(0, Icons.medication_outlined, tr(langue, 'catalogue'), 0),
              boutonBarre(1, Icons.shopping_cart_outlined, tr(langue, 'panier'),
                  cartCount(cart)),
              boutonBarre(2, Icons.receipt_long_outlined, tr(langue, 'commandes'), 0),
              // Profil : ouvre la page Profil (ce n'est pas un onglet)
              boutonBarre(3, Icons.account_circle_outlined, tr(langue, 'profil'), 0),
            ],
          ),
        ),
      ),
    );
  }

  // Un bouton de la barre du bas : icône (dans une pilule si choisi),
  // texte, et un petit point sous l'onglet choisi.
  // nombre = pastille rouge (panier), 0 = pas de pastille.
  Widget boutonBarre(int index, IconData icone, String texte, int nombre) {
    final choisi = tab == index;
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final couleur = choisi
        ? turquoise
        : (sombre ? Colors.white70 : Colors.black87);

    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (index == 3) {
            Navigator.pushNamed(context, '/profil');
          } else {
            setState(() => tab = index);
          }
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Pilule turquoise clair derrière l'icône choisie
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              decoration: BoxDecoration(
                color: choisi ? turquoise.withAlpha(50) : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Badge(
                isLabelVisible: nombre > 0,
                label: Text('$nombre'),
                child: Icon(icone, color: couleur, size: 24),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              texte,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: couleur,
                fontWeight: choisi ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            const SizedBox(height: 3),
            // Petit point sous l'onglet choisi
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: choisi ? turquoise : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// En-tête turquoise arrondi, le même partout côté client
// (Panier, Commandes, Paramètres, Profil).
// bleu: true -> en-tête bleu (pages du pharmacien)
AppBar barreTurquoise(String titre,
    {Widget? leading, List<Widget>? actions, bool bleu = false}) {
  return AppBar(
    title: Text(titre, style: const TextStyle(fontWeight: FontWeight.bold)),
    leading: leading,
    actions: actions,
    foregroundColor: Colors.white,
    backgroundColor: Colors.transparent,
    // Dégradé turquoise comme l'accueil
    flexibleSpace: Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: bleu
                ? [bleuMedical, const Color(0xFF42A5F5)]
                : [turquoise, const Color(0xFF80CBC4)]),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
    ),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.only(
        bottomLeft: Radius.circular(24),
        bottomRight: Radius.circular(24),
      ),
    ),
  );
}
