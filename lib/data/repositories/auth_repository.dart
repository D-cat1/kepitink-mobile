import 'dart:convert';
import 'package:flutter/foundation.dart';

import '../models/auth_response.dart';
import '../models/user_model.dart';
import '../services/api_client.dart';
import '../services/notification_service.dart';
import '../services/token_storage.dart';

class AuthRepository {
  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  AuthRepository({ApiClient? apiClient, TokenStorage? tokenStorage})
    : _apiClient = apiClient ?? ApiClient(),
      _tokenStorage = tokenStorage ?? TokenStorage();

  Future<AuthResponse> login(String email, String password) async {
    final response = await _apiClient.post(
      '/auth/login',
      body: {'email': email, 'password': password},
    );

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final authResponse = AuthResponse.fromJson(json);

    if (authResponse.isSuccess) {
      await _tokenStorage.saveToken(authResponse.data!.accessToken);

      // Kirim FCM token ke backend setelah login berhasil
      try {
        await NotificationService.instance.sendTokenToServer();
      } catch (e) {
        debugPrint('Gagal kirim FCM token saat login: $e');
      }
    }

    return authResponse;
  }

  Future<UserModel?> getProfile() async {
    final response = await _apiClient.getAuthenticated('/auth/profile');

    if (response.statusCode == 200) {
      try {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['data'] != null) {
          return UserModel.fromJson(json['data']);
        }
      } catch (_) {
        return null;
      }
    }

    return null;
  }

  Future<bool> isLoggedIn() async {
    return await _tokenStorage.hasToken();
  }

  /// Logout - hapus FCM token dari server, hit endpoint logout, clear local token
  Future<void> logout() async {
    // 1. Hapus FCM token dari backend sebelum logout
    try {
      await NotificationService.instance.removeTokenFromServer();
    } catch (e) {
      debugPrint('⚠️ Gagal hapus FCM token saat logout: $e');
    }

    // 2. Hit logout endpoint untuk invalidate JWT
    await _apiClient.postAuthenticated('/auth/logout');

    // 3. Hapus token lokal
    await _tokenStorage.deleteToken();
  }

  Future<void> clearSession() async {
    await _tokenStorage.deleteToken();
  }
}

