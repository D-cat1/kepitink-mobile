import 'dart:convert';
import '../models/hutang_model.dart';
import '../services/api_client.dart';

class HutangRepository {
  final ApiClient _apiClient;

  HutangRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  /// Fetch hutang (yang saya catat) with pagination
  Future<HutangListResponse> getHutang({
    int page = 1,
    String? periode,
    int limit = 10,
  }) async {
    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (periode != null && periode.isNotEmpty) {
      queryParams['periode'] = periode;
    }
    final queryString = Uri(queryParameters: queryParams).query;
    final response = await _apiClient.getAuthenticated('/hutang?$queryString');

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final List data = json['data'] ?? [];
      final pagination = json['pagination'];

      return HutangListResponse(
        hutang: data.map((e) => HutangModel.fromJson(e)).toList(),
        currentPage: pagination?['current_page'] ?? 1,
        lastPage: pagination?['last_page'] ?? 1,
      );
    }

    return HutangListResponse(hutang: [], currentPage: 1, lastPage: 1);
  }

  /// Fetch hutang saya (yang saya berhutang) with pagination
  Future<HutangListResponse> getHutangSaya({
    int page = 1,
    String? periode,
    int limit = 10,
  }) async {
    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (periode != null && periode.isNotEmpty) {
      queryParams['periode'] = periode;
    }
    final queryString = Uri(queryParameters: queryParams).query;
    final response = await _apiClient.getAuthenticated(
      '/hutang/hutang-saya?$queryString',
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final List data = json['data'] ?? [];
      final pagination = json['pagination'];

      return HutangListResponse(
        hutang: data.map((e) => HutangModel.fromJson(e)).toList(),
        currentPage: pagination?['current_page'] ?? 1,
        lastPage: pagination?['last_page'] ?? 1,
      );
    }

    return HutangListResponse(hutang: [], currentPage: 1, lastPage: 1);
  }

  /// Get hutang by id
  Future<HutangModel?> getHutangById(int id) async {
    final response = await _apiClient.getAuthenticated('/hutang/$id');

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final data = json['data'];
      if (data != null) {
        return HutangModel.fromJson(data);
      }
    }

    return null;
  }

  /// Create hutang (with friend)
  Future<bool> createHutangWithFriend({
    required int idTeman,
    required double jumlah,
    required DateTime tanggalPinjaman,
    required String metodePembayaran,
    String? catatan,
  }) async {
    final body = {
      'id_teman': idTeman,
      'jumlah': jumlah,
      'tanggal_pinjaman': tanggalPinjaman.toIso8601String().split('T')[0],
      'metode_pembayaran': metodePembayaran,
      if (catatan != null && catatan.isNotEmpty) 'catatan': catatan,
    };

    final response = await _apiClient.postAuthenticated('/hutang', body: body);

    return response.statusCode == 201 || response.statusCode == 200;
  }

  /// Create hutang (without friend)
  Future<bool> createHutang({
    required String nama,
    required double jumlah,
    required DateTime tanggalPinjaman,
    required String metodePembayaran,
    String? catatan,
  }) async {
    final body = {
      'nama': nama,
      'jumlah': jumlah,
      'tanggal_pinjaman': tanggalPinjaman.toIso8601String().split('T')[0],
      'metode_pembayaran': metodePembayaran,
      if (catatan != null && catatan.isNotEmpty) 'catatan': catatan,
    };

    final response = await _apiClient.postAuthenticated('/hutang', body: body);

    return response.statusCode == 201 || response.statusCode == 200;
  }

  /// Update hutang by id
  Future<bool> updateHutang(int id, Map<String, dynamic> body) async {
    final response = await _apiClient.putAuthenticated(
      '/hutang/$id',
      body: body,
    );
    return response.statusCode == 200;
  }

  /// Mark hutang as lunas
  Future<bool> markAsLunas(HutangModel hutang) async {
    final body = {
      'jumlah': hutang.jumlah,
      'tanggal_pinjaman': hutang.tanggalPinjaman.toIso8601String().split(
        'T',
      )[0],
      'metode_pembayaran': hutang.metodePembayaran,
      'status': 'lunas',
      if (hutang.catatan != null && hutang.catatan!.isNotEmpty)
        'catatan': hutang.catatan,
    };

    return updateHutang(hutang.id, body);
  }

  /// Delete hutang by id
  Future<bool> deleteHutang(int id) async {
    final response = await _apiClient.deleteAuthenticated('/hutang/$id');
    return response.statusCode == 200 || response.statusCode == 204;
  }
}

class HutangListResponse {
  final List<HutangModel> hutang;
  final int currentPage;
  final int lastPage;

  HutangListResponse({
    required this.hutang,
    required this.currentPage,
    required this.lastPage,
  });

  bool get hasMore => currentPage < lastPage;
}
