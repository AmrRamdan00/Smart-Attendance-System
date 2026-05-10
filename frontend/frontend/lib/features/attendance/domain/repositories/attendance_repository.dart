import '../entities/attendance_record.dart';
import '../entities/qr_code.dart';

abstract class AttendanceRepository {
  Future<List<QRCode>> getLectureQrCodes();
  Future<List<AttendanceRecord>> getAttendanceHistory(String studentId);
  Future<AttendanceRecord> markAttendance({
    required String studentId,
    required QRCode scannedCode,
  });
  Future<QRCode?> validateQrPayload(String payload);
  Future<AttendanceRecord> markAttendanceFromQrData({
    required String qrData,
    required String studentId,
  });
}
