import '../entities/dashboard_stats.dart';
import '../entities/instructor_course.dart';
import '../entities/instructor_profile.dart';
import '../entities/instructor_session_qr.dart';
import '../entities/recent_scan_record.dart';

abstract class InstructorRepository {
  Future<InstructorProfile?> login(String instructorId, String password);
  Future<List<InstructorCourse>> getCourses(String instructorId);
  Future<DashboardStats> getDashboardStats(String instructorId);
  Future<List<RecentScanRecord>> getRecentAttendanceRecords(String instructorId);
  Future<InstructorSessionQr> generateSessionQr({
    required String instructorId,
    required String courseId,
  });
}
