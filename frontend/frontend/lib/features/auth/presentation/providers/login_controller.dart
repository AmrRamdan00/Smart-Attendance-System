import 'package:flutter/foundation.dart';

import '../../domain/entities/student.dart';
import '../../domain/repositories/auth_repository.dart';

class LoginController extends ChangeNotifier {
  LoginController(this._authRepository);

  final AuthRepository _authRepository;

  bool _isLoading = false;
  String? _errorMessage;
  Student? _loggedInStudent;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Student? get loggedInStudent => _loggedInStudent;

  Future<bool> login({
    required String studentId,
    required String password,
  }) async {
    final String trimmedId = studentId.trim();
    final String trimmedPassword = password.trim();
    if (trimmedId.isEmpty) {
      _errorMessage = 'Please enter your Student ID.';
      notifyListeners();
      return false;
    }
    if (trimmedPassword.isEmpty) {
      _errorMessage = 'Please enter your password.';
      notifyListeners();
      return false;
    }

    _setLoading(true);
    _errorMessage = null;

    try {
      final Student? student = await _authRepository.login(
        studentId: trimmedId,
        password: trimmedPassword,
      );
      if (student == null) {
        _loggedInStudent = null;
        _errorMessage = 'Invalid Student ID or password.';
        return false;
      }

      _loggedInStudent = student;
      return true;
    } catch (_) {
      // Keep user messaging generic so UI remains clean while implementation
      // details (mock vs API) stay encapsulated inside data/repository layers.
      _errorMessage = 'Login failed due to a temporary issue. Please try again.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
