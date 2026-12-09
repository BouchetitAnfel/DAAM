/// Un médicament.
class Product {
  final int? id; // null quand le produit n'est pas encore créé
  final String name;
  final String description;
  final double price;
  final int quantity; // quantité en stock

  Product({
    this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.quantity,
  });


  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: int.parse(json['id'].toString()),
      name: json['name'].toString(),
      description: (json['description'] ?? '').toString(),
      price: double.parse(json['price'].toString()),
      quantity: int.parse(json['quantity'].toString()),
    );
  }

 
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'quantity': quantity,
    };
  }
}
