import '../../domain/entities/dashboard_stats.dart';
import '../../domain/entities/instructor_course.dart';
import '../../domain/entities/instructor_profile.dart';
import '../../domain/entities/instructor_session_qr.dart';
import '../../domain/entities/recent_scan_record.dart';
import '../../domain/repositories/instructor_repository.dart';
import '../datasources/instructor_api_data_source.dart';

class InstructorRepositoryImpl implements InstructorRepository {
  InstructorRepositoryImpl(this._apiDataSource);

  final InstructorApiDataSource _apiDataSource;

  @override
  Future<InstructorProfile?> login(String instructorId, String password) async {
    return _apiDataSource.login(instructorId: instructorId, password: password);
  }

  @override
  Future<List<InstructorCourse>> getCourses(String instructorId) async {
    return _apiDataSource.getCourses(instructorId);
  }

  @override
  Future<DashboardStats> getDashboardStats(String instructorId) async {
    return _apiDataSource.getDashboardStats(instructorId);
  }

  @override
  Future<List<RecentScanRecord>> getRecentAttendanceRecords(
      String instructorId) async {
    return _apiDataSource.getRecentAttendanceRecords(instructorId);
  }

  @override
  Future<InstructorSessionQr> generateSessionQr({
    required String instructorId,
    required String courseId,
  }) async {
    return _apiDataSource.generateSessionQr(
      instructorId: instructorId,
      courseId: courseId,
    );
  }
}
