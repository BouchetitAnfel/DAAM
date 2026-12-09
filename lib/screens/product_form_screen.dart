import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/product.dart';
import '../providers/products_provider.dart';
import '../widgets/loading_button.dart';

/// Formulaire du pharmacien.
/// product == null -> ajouter un produit ; sinon -> modifier ce produit.
class ProductFormScreen extends ConsumerStatefulWidget {
  final Product? product;

  const ProductFormScreen({super.key, this.product});

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();
  final priceController = TextEditingController();
  final quantityController = TextEditingController();
  bool loading = false;
  String? error;

  @override
  void initState() {
    super.initState();
   
    final product = widget.product;
    if (product != null) {
      nameController.text = product.name;
      descriptionController.text = product.description;
      priceController.text = product.price.toString();
      quantityController.text = product.quantity.toString();
    }
  }

  Future<void> save() async {
    final name = nameController.text.trim();
    final price = double.tryParse(priceController.text.replaceAll(',', '.'));
    final quantity = int.tryParse(quantityController.text);

    if (name.isEmpty || price == null || quantity == null) {
      setState(() => error = 'Remplis le nom, le prix et la quantité.');
      return;
    }

    final product = Product(
      name: name,
      description: descriptionController.text.trim(),
      price: price,
      quantity: quantity,
    );

    setState(() {
      loading = true;
      error = null;
    });

    try {
      final notifier = ref.read(productsProvider.notifier);
      if (widget.product == null) {
        await notifier.add(product);
      } else {
        await notifier.edit(widget.product!.id!, product);
      }
      if (mounted) Navigator.pop(context); // retour à la liste
    } catch (e) {
      setState(() => error = e.toString());
    }

    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.product != null;

    return Scaffold(
      appBar: AppBar(
          title: Text(isEditing ? 'Modifier le produit' : 'Nouveau produit')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextField(
            controller: nameController,
            decoration: const InputDecoration(
                labelText: 'Nom', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: descriptionController,
            decoration: const InputDecoration(
                labelText: 'Description', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: priceController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
                labelText: 'Prix (DA)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: quantityController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
                labelText: 'Quantité en stock', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          if (error != null)
            Text(error!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 16),
          LoadingButton(
            loading: loading,
            label: isEditing ? 'Enregistrer' : 'Ajouter',
            onPressed: save,
          ),
        ],
      ),
    );
  }
}
