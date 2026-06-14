import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../config/env.dart';
import 'token_storage.dart';

class ApiClient {
  final TokenStorage _tokenStorage;
  final http.Client _httpClient;

  ApiClient({TokenStorage? tokenStorage, http.Client? httpClient})
      : _tokenStorage = tokenStorage ?? TokenStorage(),
        _httpClient = httpClient ?? http.Client();

  String get _baseUrl => Env.baseUrl;

  Map<String, String> _headers({String? token}) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  /// POST request without auth
  Future<http.Response> post(String path, {Map<String, dynamic>? body}) async {
    final url = Uri.parse('$_baseUrl$path');
    return await _httpClient.post(
      url,
      headers: _headers(),
      body: body != null ? jsonEncode(body) : null,
    );
  }

  /// GET request with auth + auto refresh logic
  Future<http.Response> getAuthenticated(String path) async {
    final token = await _tokenStorage.getToken();
    if (token == null) {
      return http.Response('{"error": "No token"}', 401);
    }

    final url = Uri.parse('$_baseUrl$path');
    var response = await _httpClient.get(url, headers: _headers(token: token));

    // If not a valid JSON response (302 redirect or other), try refresh
    if (response.statusCode != 200) {
      final refreshed = await _tryRefreshToken(token);
      if (refreshed) {
        final newToken = await _tokenStorage.getToken();
        response =
            await _httpClient.get(url, headers: _headers(token: newToken));
      } else {
        // Refresh failed, clear token
        await _tokenStorage.deleteToken();
      }
    }

    return response;
  }

  /// POST request with auth
  Future<http.Response> postAuthenticated(String path,
      {Map<String, dynamic>? body}) async {
    final token = await _tokenStorage.getToken();
    if (token == null) {
      return http.Response('{"error": "No token"}', 401);
    }

    final url = Uri.parse('$_baseUrl$path');
    return await _httpClient.post(
      url,
      headers: _headers(token: token),
      body: body != null ? jsonEncode(body) : null,
    );
  }

  /// DELETE request with auth
  Future<http.Response> deleteAuthenticated(String path,
      {Map<String, dynamic>? body}) async {
    final token = await _tokenStorage.getToken();
    if (token == null) {
      return http.Response('{"error": "No token"}', 401);
    }

    final url = Uri.parse('$_baseUrl$path');
    return await _httpClient.delete(
      url,
      headers: _headers(token: token),
      body: body != null ? jsonEncode(body) : null,
    );
  }

  /// PUT request with auth
  Future<http.Response> putAuthenticated(String path,
      {Map<String, dynamic>? body}) async {
    final token = await _tokenStorage.getToken();
    if (token == null) {
      return http.Response('{"error": "No token"}', 401);
    }

    final url = Uri.parse('$_baseUrl$path');
    return await _httpClient.put(
      url,
      headers: _headers(token: token),
      body: body != null ? jsonEncode(body) : null,
    );
  }

  /// Try to refresh the token
  Future<bool> _tryRefreshToken(String token) async {
    try {
      final url = Uri.parse('$_baseUrl/auth/refresh');
      final response =
          await _httpClient.post(url, headers: _headers(token: token));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final newToken = json['data']?['access_token'];
        if (newToken != null) {
          await _tokenStorage.saveToken(newToken);
          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
