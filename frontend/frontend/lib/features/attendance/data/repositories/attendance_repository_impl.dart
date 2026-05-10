import '../../domain/entities/attendance_record.dart';
import '../../domain/entities/qr_code.dart';
import '../../domain/repositories/attendance_repository.dart';
import '../datasources/attendance_api_data_source.dart';

class AttendanceRepositoryImpl implements AttendanceRepository {
  AttendanceRepositoryImpl(this._apiDataSource);

  final AttendanceApiDataSource _apiDataSource;

  @override
  Future<List<QRCode>> getLectureQrCodes() {
    return _apiDataSource.getLectureQrCodes();
  }

  @override
  Future<List<AttendanceRecord>> getAttendanceHistory(String studentId) {
    return _apiDataSource.getAttendanceHistory(studentId);
  }

  @override
  Future<AttendanceRecord> markAttendance({
    required String studentId,
    required QRCode scannedCode,
  }) async {
    return _apiDataSource.markAttendanceFromQrData(
      qrData: scannedCode.payload,
      studentId: studentId,
    );
  }

  @override
  Future<QRCode?> validateQrPayload(String payload) async {
    return _apiDataSource.validateQrPayload(payload);
  }

  @override
  Future<AttendanceRecord> markAttendanceFromQrData({
    required String qrData,
    required String studentId,
  }) {
    return _apiDataSource.markAttendanceFromQrData(
        qrData: qrData, studentId: studentId);
  }
}
