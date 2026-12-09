import '../models/cart_item.dart';
import '../models/order.dart';
import 'api_client.dart';

/// Les commandes du client (routes /api/orders).
class OrderService {
  /// Envoie le panier au serveur. Renvoie le numéro de la commande.
  static Future<int> create(List<CartItem> cart) async {
    final List<Map<String, dynamic>> items = [];
    for (final item in cart) {
      items.add({'product_id': item.product.id, 'quantity': item.quantity});
    }

    final data = await ApiClient.post('/api/orders', {'items': items});
    return int.parse(data['order_id'].toString());
  }

  /// Les commandes du client connecté.
  static Future<List<Order>> getMine() async {
    final List data = await ApiClient.get('/api/orders');

    final List<Order> orders = [];
    for (final json in data) {
      orders.add(Order.fromJson(json));
    }
    return orders;
  }
}
