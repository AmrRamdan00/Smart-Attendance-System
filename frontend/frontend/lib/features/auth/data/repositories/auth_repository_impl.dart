import '../../domain/entities/student.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_api_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._apiDataSource);

  final AuthApiDataSource _apiDataSource;

  @override
  Future<Student?> login({
    required String studentId,
    required String password,
  }) {
    return _apiDataSource.login(studentId: studentId, password: password);
  }

  @override
  Future<void> logout() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }
}
