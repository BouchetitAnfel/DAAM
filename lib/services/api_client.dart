import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';


class ApiException implements Exception {
  final String message;
  ApiException(this.message);

  @override
  String toString() => message;
}


class ApiClient {
  
  static String? token;

  static Map<String, String> _headers() {
    final headers = {'Content-Type': 'application/json'};
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  static Uri _url(String path) => Uri.parse('$baseUrl$path');

  static Future<dynamic> get(String path) {
    return _send(http.get(_url(path), headers: _headers()));
  }

  static Future<dynamic> post(String path, Map<String, dynamic> body) {
    return _send(
        http.post(_url(path), headers: _headers(), body: jsonEncode(body)));
  }

  static Future<dynamic> put(String path, Map<String, dynamic> body) {
    return _send(
        http.put(_url(path), headers: _headers(), body: jsonEncode(body)));
  }

  static Future<dynamic> delete(String path) {
    return _send(http.delete(_url(path), headers: _headers()));
  }

  
  static Future<dynamic> _send(Future<http.Response> request) async {
    http.Response response;
    try {
      response = await request;
    } catch (e) {
      throw ApiException(
          'Impossible de joindre le serveur. Vérifie que le backend tourne (npm start).');
    }

    
    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (e) {
      data = null;
    }

    
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    
    String message = 'Erreur ${response.statusCode}';
    if (data is Map && data['message'] != null) {
      message = data['message'].toString();
    } else if (data is Map && data['error'] != null) {
      message = data['error'].toString();
    }
    throw ApiException(message);
  }
}
