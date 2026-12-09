import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/cart_item.dart';
import '../models/product.dart';
import '../services/order_service.dart';
import 'auth_provider.dart';
import 'catalog_provider.dart';
import 'orders_provider.dart';

/// Le panier du client : une liste de CartItem.

class CartNotifier extends Notifier<List<CartItem>> {
  @override
  List<CartItem> build() {
    ref.watch(authProvider);
    return [];
  }


  CartItem? _find(Product product) {
    for (final item in state) {
      if (item.product.id == product.id) return item;
    }
    return null;
  }

 
  bool add(Product product) {
    final item = _find(product);

    if (item == null) {
      if (product.quantity < 1) return false;
      state = [...state, CartItem(product: product, quantity: 1)];
      return true;
    }

    if (item.quantity >= product.quantity) return false; 
    item.quantity++;
    state = [...state];
    return true;
  }

  
  void decrease(Product product) {
    final item = _find(product);
    if (item == null) return;

    if (item.quantity > 1) {
      item.quantity--;
      state = [...state];
    } else {
      remove(product);
    }
  }

  /// Supprime la ligne complète.
  void remove(Product product) {
    state = state.where((item) => item.product.id != product.id).toList();
  }

  void clear() {
    state = [];
  }

  /// Envoie la commande au serveur, puis vide le panier.
  /// Renvoie le numéro de la commande.
  Future<int> order() async {
    final orderId = await OrderService.create(state);
    state = [];

    // Le stock a changé et il y a une nouvelle commande : on recharge.
    ref.invalidate(catalogProvider);
    ref.invalidate(ordersProvider);
    return orderId;
  }
}

final cartProvider = NotifierProvider<CartNotifier, List<CartItem>>(() {
  return CartNotifier();
});

/// Prix total du panier.
double cartTotal(List<CartItem> cart) {
  double total = 0;
  for (final item in cart) {
    total += item.subtotal;
  }
  return total;
}

/// Nombre d'articles dans le panier (pour la pastille de l'onglet).
int cartCount(List<CartItem> cart) {
  int count = 0;
  for (final item in cart) {
    count += item.quantity;
  }
  return count;
}
