/// L'utilisateur connecté, tel que le serveur le renvoie après la connexion.
class AuthUser {
  final int id;
  final String name;
  final String role; // 'pharmacist' ou 'client'
  final String token;

  AuthUser({
    required this.id,
    required this.name,
    required this.role,
    required this.token,
  });

  bool get isPharmacist => role == 'pharmacist';

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: int.parse(json['id'].toString()),
      name: json['name'].toString(),
      role: json['role'].toString(),
      token: json['token'].toString(),
    );
  }
}
