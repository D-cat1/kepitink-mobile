import 'dart:convert';
import '../models/income_model.dart';
import '../services/api_client.dart';

class IncomeRepository {
  final ApiClient _apiClient;

  IncomeRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  /// Fetch pemasukan with pagination
  Future<IncomeListResponse> getIncomes({int page = 1}) async {
    final response = await _apiClient.getAuthenticated('/pemasukan?page=$page');

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final List data = json['data'] ?? [];
      final pagination = json['pagination'];

      return IncomeListResponse(
        incomes: data.map((e) => IncomeModel.fromJson(e)).toList(),
        currentPage: pagination?['current_page'] ?? 1,
        lastPage: pagination?['last_page'] ?? 1,
      );
    }

    return IncomeListResponse(incomes: [], currentPage: 1, lastPage: 1);
  }

 
  Future<bool> deleteIncome(int id) async {
    final response = await _apiClient.deleteAuthenticated('/pemasukan/$id');
    return response.statusCode == 200 || response.statusCode == 204;
  }
}

class IncomeListResponse {
  final List<IncomeModel> incomes;
  final int currentPage;
  final int lastPage;

  IncomeListResponse({
    required this.incomes,
    required this.currentPage,
    required this.lastPage,
  });

  bool get hasMore => currentPage < lastPage;
}
