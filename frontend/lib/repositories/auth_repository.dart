import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';

class AuthRepository {
  final ApiService _apiService = ApiService();

  Future<Map<String, dynamic>> login(String identifier, String password) async {
    final response = await _apiService.post('/auth/login', {
      'email': identifier,
      'password': password,
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', response['token']);
    await prefs.setString('user_role', response['user']['role']);
    await prefs.setString('user', jsonEncode(response['user']));

    return Map<String, dynamic>.from(response as Map);
  }

  Future<Map<String, dynamic>> register(Map<String, dynamic> userData) async {
    return Map<String, dynamic>.from(await _apiService.post('/auth/register', userData) as Map);
  }

  Future<Map<String, dynamic>> verifyOtp(String phone, String otp) async {
    final response = Map<String, dynamic>.from(await _apiService.post('/auth/verify-otp', {
      'phone': phone,
      'otp': otp,
    }) as Map);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', response['token']);
    await prefs.setString('user_role', response['user']['role']);
    await prefs.setString('user', jsonEncode(response['user']));

    return response;
  }

  Future<Map<String, dynamic>> resendOtp(String phone) async {
    return Map<String, dynamic>.from(await _apiService.post('/auth/resend-otp', {
      'phone': phone,
    }) as Map);
  }

  Future<Map<String, dynamic>> forgotPassword(String email) async {
    return Map<String, dynamic>.from(await _apiService.post('/auth/forgot-password', {
      'email': email,
    }) as Map);
  }

  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String resetToken,
    required String otp,
    required String newPassword,
  }) async {
    return Map<String, dynamic>.from(await _apiService.post('/auth/reset-password', {
      'email': email,
      'resetToken': resetToken,
      'otp': otp,
      'newPassword': newPassword,
    }) as Map);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.remove('token'),
      prefs.remove('user_role'),
      prefs.remove('user'),
    ]);
    await prefs.reload();
  }

  Future<bool> isLoggedIn() async {
    final token = await _apiService.getToken();
    return token != null;
  }

  Future<Map<String, dynamic>?> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final role = prefs.getString('user_role');
    final userRaw = prefs.getString('user');
    if (token == null || role == null || userRaw == null) return null;
    return {
      'token': token,
      'role': role,
      'user': jsonDecode(userRaw) as Map<String, dynamic>,
    };
  }
}
