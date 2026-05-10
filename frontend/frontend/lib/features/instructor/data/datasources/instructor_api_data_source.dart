import '../../../../shared/network/api_client.dart';
import '../../domain/entities/dashboard_stats.dart';
import '../../domain/entities/instructor_course.dart';
import '../../domain/entities/instructor_profile.dart';
import '../../domain/entities/instructor_session_qr.dart';
import '../../domain/entities/recent_scan_record.dart';

class InstructorApiDataSource {
  InstructorApiDataSource(this._api);

  final ApiClient _api;

  Future<InstructorProfile?> login({
    required String instructorId,
    required String password,
  }) async {
    try {
      final dynamic json = await _api.postJson(
        '/auth/instructor/login',
        <String, dynamic>{
          'instructorId': instructorId,
          'password': password,
        },
      );
      final Map<String, dynamic> m = json as Map<String, dynamic>;
      return InstructorProfile(
        id: m['id'] as String,
        name: m['name'] as String,
        email: m['email'] as String,
      );
    } on ApiException catch (e) {
      if (e.statusCode == 401) return null;
      rethrow;
    }
  }

  Future<List<InstructorCourse>> getCourses(String instructorId) async {
    final dynamic json =
        await _api.getJson('/instructors/$instructorId/courses');
    final List<dynamic> list = json as List<dynamic>;
    return list.map((dynamic item) {
      final Map<String, dynamic> m = item as Map<String, dynamic>;
      return InstructorCourse(
        id: m['id'] as String,
        title: m['title'] as String,
      );
    }).toList();
  }

  Future<DashboardStats> getDashboardStats(String instructorId) async {
    final dynamic json =
        await _api.getJson('/instructors/$instructorId/dashboard-stats');
    final Map<String, dynamic> m = json as Map<String, dynamic>;
    return DashboardStats(
      totalStudents: m['totalStudents'] as int,
      presentToday: m['presentToday'] as int,
      activeSessions: m['activeSessions'] as int,
    );
  }

  Future<List<RecentScanRecord>> getRecentAttendanceRecords(
      String instructorId) async {
    final dynamic json =
        await _api.getJson('/instructors/$instructorId/recent-attendance');
    final List<dynamic> list = json as List<dynamic>;
    return list.map((dynamic item) {
      final Map<String, dynamic> m = item as Map<String, dynamic>;
      return RecentScanRecord(
        studentName: m['studentName'] as String,
        studentId: m['studentId'] as String,
        timeScanned: DateTime.parse(m['timeScanned'] as String),
      );
    }).toList();
  }

  Future<InstructorSessionQr> generateSessionQr({
    required String instructorId,
    required String courseId,
  }) async {
    final dynamic json = await _api.postJson(
      '/instructors/$instructorId/sessions',
      <String, dynamic>{
        'courseId': courseId,
        'validForMinutes': 5,
      },
    );

    final Map<String, dynamic> m = json as Map<String, dynamic>;
    return InstructorSessionQr(
      sessionId: m['sessionId'] as String,
      lectureTitle: m['lectureTitle'] as String,
      payload: m['payload'] as String,
      expiresAt: DateTime.parse(m['expiresAt'] as String),
    );
  }
}
