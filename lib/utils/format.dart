/// Affiche un prix : 250.0 -> "250.00 DA".
String formatPrice(double price) {
  return '${price.toStringAsFixed(2)} DA';
}

/// Affiche une date du serveur : "2026-11-25T10:30:00.000Z" -> "25/11/2026".
String formatDate(String text) {
  final date = DateTime.tryParse(text);
  if (date == null) return '-';
  final local = date.toLocal();
  return '${local.day}/${local.month}/${local.year}';
}
