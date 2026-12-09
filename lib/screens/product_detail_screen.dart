import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../utils/format.dart';

/// Détail d'un médicament .
class ProductDetailScreen extends ConsumerWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inStock = product.quantity > 0;

    return Scaffold(
      appBar: AppBar(title: Text(product.name)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.medication, size: 80, color: Colors.teal),
          const SizedBox(height: 16),
          Text(product.name, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 8),
          Text(formatPrice(product.price),
              style: const TextStyle(fontSize: 20, color: Colors.teal)),
          const SizedBox(height: 8),
          Text(inStock ? 'En stock : ${product.quantity}' : 'Rupture de stock'),
          const SizedBox(height: 16),
          Text(product.description.isEmpty
              ? 'Pas de description.'
              : product.description),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            icon: const Icon(Icons.add_shopping_cart),
            label: const Text('Ajouter au panier'),
            onPressed: inStock
                ? () {
                    final ok = ref.read(cartProvider.notifier).add(product);
                    final message =
                        ok ? 'Ajouté au panier' : 'Stock insuffisant';
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(message)));
                  }
                : null,
          ),
        ],
      ),
    );
  }
}
