import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/product.dart';
import '../services/product_service.dart';
import 'auth_provider.dart';

/// Pharmacien : la liste des produits, avec ajouter / modifier / supprimer.
class ProductsNotifier extends AsyncNotifier<List<Product>> {
  @override
  Future<List<Product>> build() {
    ref.watch(authProvider); // autre utilisateur -> on recharge
    return ProductService.getAll();
  }

  /// Recharge la liste depuis le serveur.
  void refresh() {
    ref.invalidateSelf();
  }

  Future<void> add(Product product) async {
    await ProductService.create(product);
    refresh();
  }

  Future<void> edit(int id, Product product) async {
    await ProductService.update(id, product);
    refresh();
  }

  Future<void> remove(int id) async {
    await ProductService.delete(id);
    refresh();
  }
}

final productsProvider =
    AsyncNotifierProvider<ProductsNotifier, List<Product>>(() {
  return ProductsNotifier();
});
