import 'package:flutter/foundation.dart';
import '../../../../data/repositories/auth_repository.dart';

class LoginViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;

  LoginViewModel({AuthRepository? authRepository})
      : _authRepository = authRepository ?? AuthRepository();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _isSuccess = false;
  bool get isSuccess => _isSuccess;

  Future<void> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    _isSuccess = false;
    notifyListeners();

    try {
      final response = await _authRepository.login(email, password);

      if (response.isSuccess) {
        _isSuccess = true;
      } else {
        _errorMessage =
            response.error?.message ?? response.msg;
      }
    } catch (e) {
      _errorMessage = 'Tidak dapat terhubung ke server';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
