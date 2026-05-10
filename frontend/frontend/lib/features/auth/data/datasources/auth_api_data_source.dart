import '../../../../shared/network/api_client.dart';
import '../models/student_model.dart';

class AuthApiDataSource {
  AuthApiDataSource(this._api);

  final ApiClient _api;

  Future<StudentModel?> login({
    required String studentId,
    required String password,
  }) async {
    try {
      final dynamic json = await _api.postJson(
        '/auth/student/login',
        <String, dynamic>{
          'studentId': studentId,
          'password': password,
        },
      );
      return StudentModel.fromJson(json as Map<String, dynamic>);
    } on ApiException catch (e) {
      if (e.statusCode == 401) return null;
      rethrow;
    }
  }
}
