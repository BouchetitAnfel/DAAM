/// Modèle Utilisateur, aligné sur la réponse de POST /api/auth/login
/// et /api/auth/register (routes/auth.js) : { id, name, email, role }.
class AppUser {
  final int id;
  final String name;
  final String email;
  final String role; // 'pharmacist' ou 'client'

  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  bool get isPharmacist => role == 'pharmacist';
  bool get isClient => role == 'client';

  /// [fallbackEmail] sert quand le backend ne renvoie pas l'email
  /// (certaines versions de routes/auth.js renvoient seulement { id, name, role, token }).
  factory AppUser.fromJson(Map<String, dynamic> json, {String fallbackEmail = ''}) {
    return AppUser(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '') as String,
      email: (json['email'] ?? fallbackEmail) as String,
      role: json['role'] as String,
    );
  }
}
