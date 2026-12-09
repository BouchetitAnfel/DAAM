import '../models/auth_user.dart';
import 'api_client.dart';


class AuthService {
  static Future<AuthUser> login(String email, String password) async {
    final data = await ApiClient.post('/api/auth/login', {
      'email': email,
      'password': password,
    });
    return AuthUser.fromJson(data);
  }

  static Future<AuthUser> register(
      String name, String email, String password, String role) async {
    final data = await ApiClient.post('/api/auth/register', {
      'name': name,
      'email': email,
      'password': password,
      'role': role,
    });
    return AuthUser.fromJson(data);
  }
}
