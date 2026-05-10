import '../entities/student.dart';

abstract class AuthRepository {
  Future<Student?> login({
    required String studentId,
    required String password,
  });
  Future<void> logout();
}
