import 'dart:convert';
import '../models/expense_model.dart';
import '../services/api_client.dart';

class ExpenseRepository {
  final ApiClient _apiClient;

  ExpenseRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  /// Fetch pengeluaran with pagination
  Future<ExpenseListResponse> getExpenses({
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

    final response = await _apiClient.getAuthenticated(
      '/pengeluaran?$queryString',
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final List data = json['data'] ?? [];
      final pagination = json['pagination'];

      return ExpenseListResponse(
        expenses: data.map((e) => ExpenseModel.fromJson(e)).toList(),
        currentPage: pagination?['current_page'] ?? 1,
        lastPage: pagination?['last_page'] ?? 1,
      );
    }

    return ExpenseListResponse(expenses: [], currentPage: 1, lastPage: 1);
  }

  /// Delete pengeluaran by id
  Future<bool> deleteExpense(int id) async {
    final response = await _apiClient.deleteAuthenticated('/pengeluaran/$id');
    return response.statusCode == 200 || response.statusCode == 204;
  }

  /// Get detail pengeluaran by id
  Future<ExpenseModel?> getExpenseDetail(int id) async {
    final response = await _apiClient.getAuthenticated('/pengeluaran/$id');
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final data = json['data'];
      if (data != null) return ExpenseModel.fromJson(data);
    }
    return null;
  }

  /// Update pengeluaran by id (PUT)
  Future<bool> updateExpense(int id, Map<String, dynamic> body) async {
    final response = await _apiClient.putAuthenticated(
      '/pengeluaran/$id',
      body: body,
    );
    return response.statusCode == 200;
  }
}

class ExpenseListResponse {
  final List<ExpenseModel> expenses;
  final int currentPage;
  final int lastPage;

  ExpenseListResponse({
    required this.expenses,
    required this.currentPage,
    required this.lastPage,
  });

  bool get hasMore => currentPage < lastPage;
}
