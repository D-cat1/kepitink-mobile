import 'dart:convert';
import '../models/notifikasi_model.dart';
import '../services/api_client.dart';

class NotifikasiRepository {
  final ApiClient _apiClient;

  NotifikasiRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  /// Ambil daftar notifikasi (paginated, with optional filter)
  Future<List<NotifikasiModel>> getNotifikasi({
    int page = 1,
    int limit = 15,
    String filter = 'semua',
  }) async {
    final response = await _apiClient.getAuthenticated(
      '/notifikasi?page=$page&limit=$limit&filter=$filter',
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final List data = json['data'] ?? [];
      return data.map((e) => NotifikasiModel.fromJson(e)).toList();
    }

    return [];
  }

  /// Ambil jumlah notifikasi belum dibaca
  Future<int> getUnreadCount() async {
    final response = await _apiClient.getAuthenticated(
      '/notifikasi/belum-dibaca',
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      return (json['data']?['count'] as int?) ?? 0;
    }

    return 0;
  }

  /// Tandai satu notifikasi sebagai dibaca
  Future<bool> markAsRead(int id) async {
    final response = await _apiClient.putAuthenticated(
      '/notifikasi/$id/baca',
    );

    return response.statusCode == 200;
  }

  /// Tandai semua notifikasi sebagai dibaca
  Future<bool> markAllAsRead() async {
    final response = await _apiClient.putAuthenticated(
      '/notifikasi/baca-semua',
    );

    return response.statusCode == 200;
  }
}
