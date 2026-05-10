import 'package:flutter/foundation.dart';

import '../../domain/entities/student.dart';
import '../../domain/repositories/auth_repository.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._authRepository);

  final AuthRepository _authRepository;

  Student? _currentStudent;
  bool _isLoading = false;
  String? _errorMessage;

  Student? get currentStudent => _currentStudent;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentStudent != null;

  Future<bool> login({
    required String studentId,
    required String password,
  }) async {
    _setLoading(true);
    _errorMessage = null;

    final Student? student = await _authRepository.login(
      studentId: studentId,
      password: password,
    );
    if (student == null) {
      _currentStudent = null;
      _errorMessage = 'Invalid Student ID or password.';
      _setLoading(false);
      return false;
    }

    _currentStudent = student;
    _setLoading(false);
    notifyListeners();
    return true;
  }

  Future<void> logout() async {
    _setLoading(true);
    await _authRepository.logout();
    _currentStudent = null;
    _errorMessage = null;
    _setLoading(false);
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
