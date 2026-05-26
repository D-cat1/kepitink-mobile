import 'dart:convert';
import '../models/category_model.dart';
import '../services/api_client.dart';

class CategoryRepository {
  final ApiClient _apiClient;

  CategoryRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  /// Fetch pengeluaran categories
  Future<List<CategoryModel>> getCategories() async {
    final response = await _apiClient.getAuthenticated('/kategori/pengeluaran');

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final List data = json['data'] ?? [];
      return data.map((e) => CategoryModel.fromJson(e)).toList();
    }

    return [];
  }

  /// Fetch tagihan categories
  Future<List<CategoryModel>> getTagihanCategories() async {
    final response = await _apiClient.getAuthenticated('/kategori/tagihan');

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final List data = json['data'] ?? [];
      return data.map((e) => CategoryModel.fromJson(e)).toList();
    }

    return [];
  }

  /// Delete a pengeluaran category by id
  Future<bool> deleteCategory(int id) async {
    final response = await _apiClient.deleteAuthenticated('/kategori/pengeluaran/$id');
    return response.statusCode == 200 || response.statusCode == 204;
  }

  /// Delete a tagihan category by id
  Future<bool> deleteTagihanCategory(int id) async {
    final response = await _apiClient.deleteAuthenticated('/kategori/tagihan/$id');
    return response.statusCode == 200 || response.statusCode == 204;
  }

  /// Create a new category
  Future<CategoryModel?> createCategory({
    required String nama,
    required String deskripsi,
    String? emoji,
    String? warna,
  }) async {
    final response = await _apiClient.postAuthenticated(
      '/kategori/pengeluaran',
      body: {
        'nama': nama,
        'deskripsi': deskripsi,
        if (emoji != null && emoji.isNotEmpty) 'emoji': emoji,
        if (warna != null && warna.isNotEmpty) 'warna': warna,
      },
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final json = jsonDecode(response.body);
      final data = json['data'] ?? json;
      if (data is Map<String, dynamic>) {
        return CategoryModel.fromJson(data);
      }
    }
    return null;
  }

  /// Create a new tagihan category
  Future<CategoryModel?> createTagihanCategory({
    required String nama,
    required String deskripsi,
    String? emoji,
    String? warna,
  }) async {
    final response = await _apiClient.postAuthenticated(
      '/kategori/tagihan',
      body: {
        'nama': nama,
        'deskripsi': deskripsi,
        if (emoji != null && emoji.isNotEmpty) 'emoji': emoji,
        if (warna != null && warna.isNotEmpty) 'warna': warna,
      },
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final json = jsonDecode(response.body);
      final data = json['data'] ?? json;
      if (data is Map<String, dynamic>) {
        return CategoryModel.fromJson(data);
      }
    }
    return null;
  }
}
