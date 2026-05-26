import 'dart:convert';
import '../services/api_client.dart';

class DashboardRepository {
  final ApiClient _apiClient;

  DashboardRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  Future<Map<String, dynamic>?> getDashboard({String filter = 'bulan_ini'}) async {
    final response =
        await _apiClient.getAuthenticated('/dashboard?filter=$filter');
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      return json['data'] as Map<String, dynamic>?;
    }
    return null;
  }

  Future<Map<String, dynamic>?> getBatasHarian() async {
    final response = await _apiClient.getAuthenticated('/batas-harian');
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      return json['data'] as Map<String, dynamic>?;
    }
    return null;
  }

  Future<bool> setBatasHarian(double batas) async {
    final response = await _apiClient.postAuthenticated(
      '/batas-harian',
      body: {'batas': batas},
    );
    return response.statusCode == 200;
  }
}
