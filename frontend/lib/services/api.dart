import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class TokenExpiredException implements Exception {
  final String message = 'Token has expired';
}

class Api {
  static const baseUrl = 'http://10.0.2.2:8000';

  // Guardar y recuperar token
  static Future<String?> _token() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getString('token');
  }

  static Future<String?> getToken() async => await _token();

  static Future<void> saveToken(String token) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString('token', token);
  }

  static Future<void> handleTokenExpired(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');

    if (context.mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sesión expirada. Por favor, inicia sesión nuevamente.'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  // Registro
  static Future<bool> register(String email, String password) async {
    final res = await http.post(
      Uri.parse('$baseUrl/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (res.statusCode == 200) {
      final token = jsonDecode(res.body)['access_token'];
      await saveToken(token);
      return true;
    }
    return false;
  }

  // Login
  static Future<bool> login(String email, String password) async {
    final res = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (res.statusCode == 200) {
      final token = jsonDecode(res.body)['access_token'];
      await saveToken(token);
      return true;
    }
    return false;
  }

  // ===== MÉTODOS CON MANEJO DE TOKEN EXPIRADO =====
  static Future<List<dynamic>> getCategories() async {
    final t = await _token();
    if (t == null) throw Exception('No hay token disponible, haz login primero');

    final res = await http.get(
      Uri.parse('$baseUrl/categories'),
      headers: {'Authorization': 'Bearer $t', 'Content-Type': 'application/json'},
    );

    if (res.statusCode == 401) throw TokenExpiredException();
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception('Error cargando categorías');
  }

  static Future<List<dynamic>> getTransactions() async {
    final t = await _token();
    if (t == null) throw Exception('No hay token disponible, haz login primero');

    final res = await http.get(
      Uri.parse('$baseUrl/transactions'),
      headers: {'Authorization': 'Bearer $t', 'Content-Type': 'application/json'},
    );

    if (res.statusCode == 401) throw TokenExpiredException();
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception('Error cargando transacciones');
  }

  static Future<bool> createTransaction(Map<String, dynamic> data) async {
    final t = await _token();
    if (t == null) throw Exception('No hay token disponible, haz login primero');

    final res = await http.post(
      Uri.parse('$baseUrl/transactions'),
      headers: {'Authorization': 'Bearer $t', 'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );

    if (res.statusCode == 401) throw TokenExpiredException();
    return res.statusCode == 200;
  }

  static Future<bool> updateTransaction(int txId, Map<String, dynamic> data) async {
    final t = await _token();
    if (t == null) throw Exception('No hay token disponible, haz login primero');

    final res = await http.put(
      Uri.parse('$baseUrl/transactions/$txId'),
      headers: {'Authorization': 'Bearer $t', 'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );

    if (res.statusCode == 401) throw TokenExpiredException();
    return res.statusCode == 200;
  }

  static Future<bool> deleteTransaction(int txId) async {
    final t = await _token();
    if (t == null) throw Exception('No hay token disponible, haz login primero');

    final res = await http.delete(
      Uri.parse('$baseUrl/transactions/$txId'),
      headers: {'Authorization': 'Bearer $t', 'Content-Type': 'application/json'},
    );

    if (res.statusCode == 401) throw TokenExpiredException();
    return res.statusCode == 200;
  }

  // Obtener perfil del usuario
  static Future<Map<String, dynamic>> getUserProfile() async {
    final t = await _token();
    if (t == null) throw Exception('No hay token disponible, haz login primero');

    final res = await http.get(
      Uri.parse('$baseUrl/user/profile'),
      headers: {'Authorization': 'Bearer $t', 'Content-Type': 'application/json'},
    );

    if (res.statusCode == 401) throw TokenExpiredException();
    if (res.statusCode == 200) return jsonDecode(res.body);
    throw Exception('Error al cargar perfil');
  }

  // Actualizar email
  static Future<bool> updateEmail(String currentPassword, String newEmail) async {
    final t = await _token();
    if (t == null) throw Exception('No hay token disponible, haz login primero');

    final res = await http.put(
      Uri.parse('$baseUrl/user/update-email'),
      headers: {'Authorization': 'Bearer $t', 'Content-Type': 'application/json'},
      body: jsonEncode({'current_password': currentPassword, 'new_email': newEmail}),
    );

    if (res.statusCode == 401) throw TokenExpiredException();
    if (res.statusCode == 200) return true;
    if (res.statusCode == 400) throw Exception(jsonDecode(res.body)['detail'] ?? 'Error en la validación');
    return false;
  }

  // Actualizar contraseña
  static Future<bool> updatePassword(String currentPassword, String newPassword) async {
    final t = await _token();
    if (t == null) throw Exception('No hay token disponible, haz login primero');

    final res = await http.put(
      Uri.parse('$baseUrl/user/update-password'),
      headers: {'Authorization': 'Bearer $t', 'Content-Type': 'application/json'},
      body: jsonEncode({'current_password': currentPassword, 'new_password': newPassword}),
    );

    if (res.statusCode == 401) throw TokenExpiredException();
    if (res.statusCode == 200) return true;
    if (res.statusCode == 400) throw Exception(jsonDecode(res.body)['detail'] ?? 'Error en la validación');
    return false;
  }

  // Logout
  static Future<void> logout() async {
    final sp = await SharedPreferences.getInstance();
    await sp.remove('token');
  }
}
