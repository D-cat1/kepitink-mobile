import 'package:flutter/foundation.dart';
import '../../../../data/models/user_model.dart';
import '../../../../data/repositories/auth_repository.dart';

class HomeViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;

  HomeViewModel({AuthRepository? authRepository})
      : _authRepository = authRepository ?? AuthRepository();

  UserModel? _user;
  UserModel? get user => _user;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _sessionExpired = false;
  bool get sessionExpired => _sessionExpired;

  Future<void> loadProfile() async {
    _isLoading = true;
    _sessionExpired = false;
    notifyListeners();

    try {
      final profile = await _authRepository.getProfile();

      if (profile != null) {
        _user = profile;
      } else {
        // Profile fetch failed, token might be invalid
        _sessionExpired = true;
        await _authRepository.clearSession();
      }
    } catch (e) {
      _sessionExpired = true;
      await _authRepository.clearSession();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
