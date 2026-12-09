/// Une commande du client.
class Order {
  final int id;
  final double totalPrice;
  final String status;
  final String date;
  final List<OrderItem> items;

  Order({
    required this.id,
    required this.totalPrice,
    required this.status,
    required this.date,
    required this.items,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    final List<OrderItem> items = [];
    for (final itemJson in json['items'] ?? []) {
      items.add(OrderItem.fromJson(itemJson));
    }

    return Order(
      id: int.parse(json['id'].toString()),
      totalPrice: double.parse(json['total_price'].toString()),
      status: (json['status'] ?? '').toString(),
      date: (json['order_date'] ?? '').toString(),
      items: items,
    );
  }
}

/// Un médicament dans une commande.
class OrderItem {
  final String name;
  final int quantity;
  final double unitPrice;

  OrderItem({
    required this.name,
    required this.quantity,
    required this.unitPrice,
  });

  double get subtotal => unitPrice * quantity;

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      name: (json['name'] ?? '').toString(),
      quantity: int.parse(json['quantity'].toString()),
      unitPrice: double.parse(json['unit_price'].toString()),
    );
  }
}
