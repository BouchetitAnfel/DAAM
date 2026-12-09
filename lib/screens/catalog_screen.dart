import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/product.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/catalog_provider.dart';
import '../providers/settings_provider.dart';
import '../services/search_history.dart';
import '../utils/format.dart';
import '../utils/traductions.dart';
import '../widgets/error_view.dart';
import 'login_screen.dart' show bleuMedical, turquoise;

// Page d'accueil du client (onglet Catalogue).
// De haut en bas : en-tête, recherche, petites étiquettes, bannière,
// catégories, puis la liste des produits.
// Tout est dans UNE ListView : la page défile, donc pas de "BOTTOM OVERFLOWED".
class CatalogScreen extends ConsumerStatefulWidget {
  // Appelé quand on touche "Commander maintenant" (ouvre l'onglet Panier)
  final VoidCallback? onPanier;

  const CatalogScreen({super.key, this.onPanier});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  final searchController = TextEditingController();
  List<String> recherches = []; // dernières recherches (Exercice 06)
  String categorieChoisie = ''; // '' = toutes les catégories

  @override
  void initState() {
    super.initState();
    chargerRecherches();
  }

  Future<void> chargerRecherches() async {
    final liste = await SearchHistory.lire();
    setState(() => recherches = liste);
  }

  // Lance une recherche et la sauvegarde
  Future<void> rechercher(String text) async {
    final recherche = text.trim();
    searchController.text = recherche;
    ref.read(searchProvider.notifier).state = recherche;
    await SearchHistory.ajouter(recherche);
    chargerRecherches();
  }

  Future<void> effacerRecherches() async {
    await SearchHistory.effacer();
    chargerRecherches();
  }

  void addToCart(Product product, String langue) {
    final ok = ref.read(cartProvider.notifier).add(product);
    final message = ok
        ? '${product.name} ${tr(langue, 'ajoutePanier')}'
        : tr(langue, 'stockInsuffisant');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  // Ouvre une page (profil, paramètres) puis redessine au retour
  // (pour afficher la nouvelle photo de profil par exemple)
  Future<void> ouvrir(String route) async {
    await Navigator.pushNamed(context, route);
    setState(() {});
  }

  // Toucher une catégorie : on la choisit. La toucher encore : on l'enlève.
  void choisirCategorie(String cle) {
    setState(() {
      categorieChoisie = (categorieChoisie == cle) ? '' : cle;
    });
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(catalogProvider);
    final langue = ref.watch(langueProvider);
    final user = ref.watch(authProvider)!;
    final sombre = Theme.of(context).brightness == Brightness.dark;

    // Couleur des cartes blanches (gris foncé en mode sombre)
    final couleurCarte = sombre ? const Color(0xFF263238) : Colors.white;

    // Photo du profil (Exercice 07), si elle existe sur le téléphone
    final photo = prefs.getString('profil_${user.id}_photo') ?? '';
    final aUnePhoto = photo.isNotEmpty && File(photo).existsSync();

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // ================= 1. EN-TÊTE TURQUOISE =================
        Container(
          // On laisse la place de la barre d'état du téléphone (heure, batterie)
          padding: EdgeInsets.fromLTRB(
              16, MediaQuery.of(context).padding.top + 16, 16, 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: sombre
                  ? [const Color(0xFF00695C), const Color(0xFF004D40)]
                  : [turquoise, const Color(0xFF80CBC4)],
            ),
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(28),
              bottomRight: Radius.circular(28),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Bonjour + boutons ronds ---
              Row(
                children: [
                  // Expanded : le texte prend la place libre, et "..." s'il est trop long
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${tr(langue, 'bonjour')}, ${user.name} 👋',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tr(langue, 'prenezSoin'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  // Avatar -> page Profil (Exercice 07)
                  GestureDetector(
                    onTap: () => ouvrir('/profil'),
                    child: CircleAvatar(
                      radius: 21,
                      backgroundColor: Colors.white,
                      child: CircleAvatar(
                        radius: 19,
                        backgroundColor: const Color(0xFFE0F2F1),
                        backgroundImage:
                            aUnePhoto ? FileImage(File(photo)) : null,
                        child: aUnePhoto
                            ? null
                            : const Icon(Icons.person, color: turquoise),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Paramètres (Exercice 06)
                  boutonRond(Icons.settings, () => ouvrir('/parametres')),
                  const SizedBox(width: 6),
                  // Notifications (pas encore de notifications dans l'app)
                  boutonRond(Icons.notifications_none, () {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(tr(langue, 'aucuneNotification'))));
                  }),
                  const SizedBox(width: 6),
                  // Déconnexion
                  boutonRond(Icons.logout,
                      () => ref.read(authProvider.notifier).logout()),
                ],
              ),
              const SizedBox(height: 18),

              // --- Barre de recherche arrondie ---
              Container(
                decoration: BoxDecoration(
                  color: couleurCarte,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: TextField(
                  controller: searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: rechercher,
                  decoration: InputDecoration(
                    hintText: tr(langue, 'rechercher'),
                    prefixIcon: const Icon(Icons.search, color: turquoise),
                    // Petite croix pour tout réafficher
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.close, color: Colors.grey),
                      onPressed: () {
                        searchController.clear();
                        ref.read(searchProvider.notifier).state = '';
                      },
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),

              // --- Dernières recherches (Exercice 06) ---
              if (recherches.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.history, size: 18, color: Colors.white),
                    const SizedBox(width: 6),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final r in recherches)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ActionChip(
                                  label: Text(r),
                                  onPressed: () => rechercher(r),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: tr(langue, 'effacer'),
                      icon: const Icon(Icons.clear_all, color: Colors.white),
                      onPressed: effacerRecherches,
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),

              // --- Petites étiquettes (défilent sur le côté) ---
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    etiquette(Icons.bolt, tr(langue, 'rapide')),
                    etiquette(Icons.medication, tr(langue, 'ordonnance')),
                    etiquette(Icons.local_shipping, tr(langue, 'livraison24h')),
                    etiquette(Icons.chat_bubble_outline, tr(langue, 'pharmacien')),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ================= 2. BANNIÈRE PROMO =================
        // L'image assets/banniere.png remplit toute la bannière (BoxFit.cover).
        // Si l'image n'existe pas, on voit le dégradé turquoise -> bleu.
        Container(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          clipBehavior: Clip.antiAlias, // coupe l'image aux coins arrondis
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [turquoise, bleuMedical]),
            borderRadius: BorderRadius.circular(20),
            image: DecorationImage(
              image: const AssetImage('assets/banniere.png'),
              fit: BoxFit.cover,
              onError: (error, stack) {}, // pas d'image : on garde le dégradé
            ),
          ),
          // Voile turquoise à gauche pour bien lire le texte sur la photo
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 22),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  turquoise.withAlpha(230),
                  turquoise.withAlpha(120),
                  Colors.transparent,
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(langue, 'promoTitre'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  tr(langue, 'promoSousTitre'),
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: widget.onPanier,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: turquoise,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                  ),
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: Text(tr(langue, 'commanderMaintenant')),
                ),
              ],
            ),
          ),
        ),

        // ================= 3. CATÉGORIES =================
        titreSection(tr(langue, 'categories')),
        SizedBox(
          height: 105, // hauteur fixe pour la ligne qui défile
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final cle in categories.keys)
                categorie(cle, tr(langue, cle), couleurCarte),
            ],
          ),
        ),

        // ================= 4. PRODUITS POPULAIRES =================
        titreSection(categorieChoisie == ''
            ? tr(langue, 'produitsPopulaires')
            : tr(langue, categorieChoisie)),
        // .when : 3 cas -> chargement, erreur, données
        products.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(30),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => ErrorView(
            message: e.toString(),
            onRetry: () => ref.invalidate(catalogProvider),
          ),
          data: (tousLesProduits) {
            // On garde seulement les produits de la catégorie choisie
            final list = [
              for (final p in tousLesProduits)
                if (categorieChoisie == '' || categorieDe(p) == categorieChoisie)
                  p
            ];
            if (list.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(30),
                child: Center(child: Text(tr(langue, 'aucunProduit'))),
              );
            }
            return Column(
              children: [
                for (final product in list)
                  carteProduit(product, langue, couleurCarte),
                const SizedBox(height: 16),
              ],
            );
          },
        ),
      ],
    );
  }

  // ----- Petits morceaux réutilisés plusieurs fois -----

  // Bouton rond blanc transparent de l'en-tête
  Widget boutonRond(IconData icone, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white24,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white54),
        ),
        child: Icon(icone, color: Colors.white, size: 20),
      ),
    );
  }

  // Étiquette arrondie (Rapide, Ordonnance...)
  Widget etiquette(IconData icone, String texte) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white54),
      ),
      child: Row(
        children: [
          Icon(icone, size: 16, color: Colors.white),
          const SizedBox(width: 5),
          Text(texte, style: const TextStyle(color: Colors.white)),
        ],
      ),
    );
  }

  // Titre d'une partie ("Catégories", "Produits populaires")
  Widget titreSection(String texte) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
      child: Text(
        texte,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  // Une catégorie : un rond avec une image (ou une icône) et le nom dessous.
  // Elle est turquoise quand elle est choisie.
  Widget categorie(String cle, String nom, Color couleurCarte) {
    final choisie = categorieChoisie == cle;
    return GestureDetector(
      onTap: () => choisirCategorie(cle),
      child: Container(
      width: 82,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: choisie ? const Color(0xFFB2DFDB) : couleurCarte,
              shape: BoxShape.circle,
              border: Border.all(
                  color: choisie ? turquoise : const Color(0xFFB2DFDB),
                  width: choisie ? 3 : 2),
            ),
            child: imageCategorie(cle, 30),
          ),
          const SizedBox(height: 6),
          Text(
            nom,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 12,
                fontWeight: choisie ? FontWeight.bold : FontWeight.normal),
          ),
        ],
      ),
      ),
    );
  }

  // Une carte produit : icône, nom, prix, stock, bouton panier
  Widget carteProduit(Product product, String langue, Color couleurCarte) {
    final enStock = product.quantity > 0;

    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/produit', arguments: product),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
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
            // "Image" du produit (pas d'image dans la base -> une icône)
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: const Color(0xFFE0F2F1),
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.all(10),
              child: imageCategorie(categorieDe(product), 38),
            ),
            const SizedBox(width: 12),
            // Nom, prix et stock (Expanded : prend la place du milieu)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatPrice(product.price),
                    style: const TextStyle(
                        color: turquoise,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  // Badge vert (en stock) ou orange (rupture)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: enStock
                          ? const Color(0xFFE8F5E9)
                          : const Color(0xFFFFF3E0),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      enStock
                          ? '✓ ${tr(langue, 'enStock')} : ${product.quantity}'
                          : '⚠ ${tr(langue, 'rupture')}',
                      style: TextStyle(
                        fontSize: 12,
                        color: enStock ? Colors.green[800] : Colors.orange[900],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Bouton panier turquoise (gris si rupture de stock)
            Container(
              decoration: BoxDecoration(
                color: enStock ? turquoise : Colors.grey,
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                icon: const Icon(Icons.add_shopping_cart, color: Colors.white),
                disabledColor: Colors.white70,
                onPressed: enStock ? () => addToCart(product, langue) : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ===================== CATÉGORIES (sans backend) =====================
// La base de données n'a pas de catégorie : on la DEVINE avec des mots
// du nom et de la description du produit.
// Pour ajouter un mot : ajoute-le (en minuscules, sans accent) dans la bonne liste.
const categories = {
  'catMedicaments': [], // par défaut : tout ce qui n'est pas dans les autres
  'catComplements': ['vitamine', 'vitamin', 'magnesium', 'omega', 'zinc',
      'complement', 'supplement', 'calcium', 'probiotique', 'collagene'],
  'catDermo': ['serum', 'creme', 'cream', 'gel', 'lotion', 'shampo', 'savon',
      'dermo', 'cosmetique', 'solaire', 'spf', 'baume', 'huile', 'lait corps'],
};

// Icône de chaque catégorie (si pas d'image dans assets/)
const iconesCategories = {
  'catMedicaments': Icons.medication,
  'catComplements': Icons.spa,
  'catDermo': Icons.face,
};

// Enlève les accents pour comparer facilement ("Sérum" -> "serum")
String sansAccent(String texte) {
  return texte
      .toLowerCase()
      .replaceAll(RegExp('[éèêë]'), 'e')
      .replaceAll(RegExp('[àâä]'), 'a')
      .replaceAll(RegExp('[îï]'), 'i')
      .replaceAll(RegExp('[ôö]'), 'o')
      .replaceAll(RegExp('[ùûü]'), 'u')
      .replaceAll('ç', 'c');
}

// Donne la catégorie d'un produit, par exemple 'catDermo' pour "Sérum"
String categorieDe(Product product) {
  return categorieDuTexte('${product.name} ${product.description}');
}

// Pareil, mais à partir d'un texte (utilisé aussi dans la page Commandes)
String categorieDuTexte(String nom) {
  final texte = sansAccent('$nom ');
  for (final cle in categories.keys) {
    for (final mot in categories[cle]!) {
      if (texte.contains(mot)) return cle;
    }
  }
  return 'catMedicaments'; // Panadol, Doliprane, sirop...
}

// Image de la catégorie : assets/catDermo.png (par exemple) si tu l'ajoutes,
// sinon l'icône turquoise.
Widget imageCategorie(String cle, double taille) {
  return Image.asset(
    'assets/$cle.png',
    errorBuilder: (context, error, stack) =>
        Icon(iconesCategories[cle], color: turquoise, size: taille),
  );
}
