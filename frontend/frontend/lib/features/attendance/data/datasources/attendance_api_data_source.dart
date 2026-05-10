import '../../../../shared/network/api_client.dart';
import '../models/attendance_record_model.dart';
import '../models/qr_code_model.dart';

class AttendanceApiDataSource {
  AttendanceApiDataSource(this._api);

  final ApiClient _api;

  Future<List<AttendanceRecordModel>> getAttendanceHistory(
      String studentId) async {
    final dynamic json = await _api.getJson('/students/$studentId/attendance');
    final List<dynamic> list = (json as List<dynamic>);
    return list
        .map((dynamic item) =>
            AttendanceRecordModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<QRCodeModel?> validateQrPayload(String payload) async {
    try {
      final dynamic json = await _api.postJson(
        '/qr/validate',
        <String, dynamic>{'payload': payload},
      );
      return QRCodeModel.fromJson(json as Map<String, dynamic>);
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<AttendanceRecordModel> markAttendanceFromQrData({
    required String qrData,
    required String studentId,
  }) async {
    try {
      final dynamic json = await _api.postJson(
        '/attendance/scan',
        <String, dynamic>{
          'studentId': studentId,
          'qrData': qrData,
        },
      );
      return AttendanceRecordModel.fromJson(json as Map<String, dynamic>);
    } on ApiException catch (e) {
      // Preserve backend message for UI.
      throw Exception(e.message);
    }
  }

  /// Backend currently has no "list all QR codes" endpoint.
  /// This is only used by the mock QR generator screen.
  Future<List<QRCodeModel>> getLectureQrCodes() async {
    return <QRCodeModel>[];
  }
}
