import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/auth_user.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';


class AuthNotifier extends Notifier<AuthUser?> {
  @override
  AuthUser? build() {
    return null; 
  }

  Future<void> login(String email, String password) async {
    final user = await AuthService.login(email, password);
    ApiClient.token = user.token; 
    state = user;
  }

  Future<void> register(
      String name, String email, String password, String role) async {
    final user = await AuthService.register(name, email, password, role);
    ApiClient.token = user.token;
    state = user;
  }

  void logout() {
    ApiClient.token = null;
    state = null;
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthUser?>(() {
  return AuthNotifier();
});
