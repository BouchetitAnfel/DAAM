import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/product.dart';
import '../services/product_service.dart';
import 'auth_provider.dart';

/// Le texte recherché dans le catalogue ('' = tout afficher).
final searchProvider = StateProvider<String>((ref) => '');

/// Catalogue du client.
/// Il se recharge tout seul quand la recherche ou l'utilisateur change.
final catalogProvider = FutureProvider<List<Product>>((ref) {
  ref.watch(authProvider);
  final search = ref.watch(searchProvider);
  return ProductService.getAll(search: search);
});
