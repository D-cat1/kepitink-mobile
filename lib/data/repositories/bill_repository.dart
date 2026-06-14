import 'dart:convert';
import '../models/bill_model.dart';
import '../services/api_client.dart';

class BillRepository {
  final ApiClient _apiClient;

  BillRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  /// Fetch tagihan with pagination
  Future<BillListResponse> getBills({
    int page = 1,
    String? periode,
    int limit = 10,
  }) async {
    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    // Jika periode dikirim (tidak null), masukkan ke dalam query params
    if (periode != null && periode.isNotEmpty) {
      queryParams['periode'] = periode;
    }
    final queryString = Uri(queryParameters: queryParams).query;
    final response = await _apiClient.getAuthenticated('/tagihan?$queryString');

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final List data = json['data'] ?? [];
      final pagination = json['pagination'];

      return BillListResponse(
        bills: data.map((e) => BillModel.fromJson(e)).toList(),
        currentPage: pagination?['current_page'] ?? 1,
        lastPage: pagination?['last_page'] ?? 1,
      );
    }

    return BillListResponse(bills: [], currentPage: 1, lastPage: 1);
  }

  /// Delete tagihan by id
  Future<bool> deleteBill(int id) async {
    final response = await _apiClient.deleteAuthenticated('/tagihan/$id');
    return response.statusCode == 200 || response.statusCode == 204;
  }

  /// Update tagihan by id (PUT)
  Future<bool> updateBill(int id, Map<String, dynamic> body) async {
    final response = await _apiClient.putAuthenticated(
      '/tagihan/$id',
      body: body,
    );
    return response.statusCode == 200;
  }

  /// Mark tagihan as lunas (send full payload with status changed)
  Future<bool> markAsLunas(BillModel bill) async {
    final dateFormatted =
        '${bill.jatuhTempo.year}-${bill.jatuhTempo.month.toString().padLeft(2, '0')}-${bill.jatuhTempo.day.toString().padLeft(2, '0')}';
    final response = await _apiClient.putAuthenticated(
      '/tagihan/${bill.id}',
      body: {
        'id_kategori': bill.kategoriId,
        'nama': bill.nama,
        'nominal': bill.nominal,
        'jatuh_tempo': dateFormatted,
        'status': 'lunas',
        'metode_pembayaran': bill.metodePembayaran,
        'pengulangan': bill.pengulangan,
        'catatan': bill.catatan ?? '',
      },
    );
    return response.statusCode == 200;
  }
}

class BillListResponse {
  final List<BillModel> bills;
  final int currentPage;
  final int lastPage;

  BillListResponse({
    required this.bills,
    required this.currentPage,
    required this.lastPage,
  });

  bool get hasMore => currentPage < lastPage;
}
