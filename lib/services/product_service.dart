import '../models/product.dart';
import 'api_client.dart';


class ProductService {
  /// Liste des produits. [search] = texte recherché (vide = tout).
  static Future<List<Product>> getAll({String search = ''}) async {
    String path = '/api/products';
    if (search.isNotEmpty) {
      path = '/api/products?search=${Uri.encodeQueryComponent(search)}';
    }
    final List data = await ApiClient.get(path);

    final List<Product> products = [];
    for (final json in data) {
      products.add(Product.fromJson(json));
    }
    return products;
  }

  // Les 3 fonctions suivantes sont réservées au pharmacien
  // (le serveur vérifie le rôle).

  static Future<void> create(Product product) async {
    await ApiClient.post('/api/products', product.toJson());
  }

  static Future<void> update(int id, Product product) async {
    await ApiClient.put('/api/products/$id', product.toJson());
  }

  static Future<void> delete(int id) async {
    await ApiClient.delete('/api/products/$id');
  }
}
