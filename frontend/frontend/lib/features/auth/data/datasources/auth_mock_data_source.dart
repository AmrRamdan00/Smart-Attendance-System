import '../models/student_model.dart';

class AuthMockDataSource {
  // In mock mode, credentials are hard-coded to emulate backend validation.
  // This contract mirrors what a future API login endpoint would do.
  final Map<String, String> _passwordByStudentId = const <String, String>{
    'STU1001': 'Pass@1001',
    'STU1002': 'Pass@1002',
  };

  final List<StudentModel> _students = const [
    StudentModel(
      id: 'STU1001',
      name: 'Ahmed Ali',
      email: 'ahmed.ali@university.edu',
      department: 'Computer Science',
      level: 3,
    ),
    StudentModel(
      id: 'STU1002',
      name: 'Sara Hassan',
      email: 'sara.hassan@university.edu',
      department: 'Information Systems',
      level: 2,
    ),
  ];

  Future<StudentModel?> login({
    required String studentId,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final String? expectedPassword = _passwordByStudentId[studentId];
    if (expectedPassword == null || expectedPassword != password) {
      return null;
    }

    try {
      return _students.firstWhere((student) => student.id == studentId);
    } catch (_) {
      return null;
    }
  }
}
