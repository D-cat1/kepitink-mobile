import 'dart:convert';
import '../models/pertemanan_model.dart';
import '../services/api_client.dart';

class PertemananRepository {
  final ApiClient _apiClient;

  PertemananRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  /// List teman (status accepted), optional search by name/email
  Future<List<PertemananModel>> getTemanList({String? cari}) async {
    String path = '/pertemanan';
    if (cari != null && cari.isNotEmpty) {
      final queryString = Uri(queryParameters: {'cari': cari}).query;
      path = '/pertemanan?$queryString';
    }

    final response = await _apiClient.getAuthenticated(path);

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final List data = json['data'] ?? [];
      return data.map((e) => PertemananModel.fromJson(e)).toList();
    }

    return [];
  }

  /// List permintaan masuk (pending in)
  Future<List<PertemananModel>> getPermintaanMasuk() async {
    final response = await _apiClient.getAuthenticated(
      '/pertemanan/permintaan-masuk',
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final List data = json['data'] ?? [];
      return data.map((e) => PertemananModel.fromJson(e)).toList();
    }

    return [];
  }

  /// List permintaan terkirim (pending out)
  Future<List<PertemananModel>> getPermintaanTerkirim() async {
    final response = await _apiClient.getAuthenticated(
      '/pertemanan/permintaan-terkirim',
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final List data = json['data'] ?? [];
      return data.map((e) => PertemananModel.fromJson(e)).toList();
    }

    return [];
  }

  /// Cari user by email
  Future<SearchUserResponse?> cariUser(String email) async {
    final response = await _apiClient.postAuthenticated(
      '/pertemanan/cari-user',
      body: {'email': email},
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      if (json['data'] != null) {
        return SearchUserResponse.fromJson(json['data']);
      }
    }

    // Return error message if available
    if (response.statusCode == 404 || response.statusCode == 422) {
      final json = jsonDecode(response.body);
      throw Exception(json['msg'] ?? 'User tidak ditemukan');
    }

    return null;
  }

  /// Kirim permintaan pertemanan
  Future<bool> kirimPermintaan(String email) async {
    final response = await _apiClient.postAuthenticated(
      '/pertemanan/kirim',
      body: {'email': email},
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return true;
    }

    if (response.statusCode == 422 || response.statusCode == 400) {
      final json = jsonDecode(response.body);
      throw Exception(json['msg'] ?? 'Gagal mengirim permintaan');
    }

    return false;
  }

  /// Terima permintaan pertemanan
  Future<bool> terimaPermintaan(int id) async {
    final response = await _apiClient.putAuthenticated(
      '/pertemanan/terima/$id',
    );

    return response.statusCode == 200;
  }

  /// Hapus/tolak pertemanan (works for: cancel sent, reject incoming, remove friend)
  Future<bool> hapusPertemanan(int id) async {
    final response = await _apiClient.deleteAuthenticated('/pertemanan/$id');

    return response.statusCode == 200 || response.statusCode == 204;
  }
}
