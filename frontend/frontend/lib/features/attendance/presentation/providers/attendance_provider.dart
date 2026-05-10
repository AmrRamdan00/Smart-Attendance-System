import 'package:flutter/foundation.dart';

import '../../domain/entities/attendance_record.dart';
import '../../domain/entities/qr_code.dart';
import '../../domain/repositories/attendance_repository.dart';

class AttendanceProvider extends ChangeNotifier {
  AttendanceProvider(this._attendanceRepository);

  final AttendanceRepository _attendanceRepository;

  final List<AttendanceRecord> _records = <AttendanceRecord>[];
  bool _isBusy = false;
  String? _errorMessage;

  List<AttendanceRecord> get records => List<AttendanceRecord>.unmodifiable(_records);
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;

  Future<void> loadHistory(String studentId) async {
    _setBusy(true);
    _errorMessage = null;
    try {
      final List<AttendanceRecord> history = await _attendanceRepository.getAttendanceHistory(
        studentId,
      );
      _records
        ..clear()
        ..addAll(history);
    } catch (_) {
      _errorMessage = 'Unable to load attendance history.';
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> processScannedPayload({
    required String studentId,
    required String payload,
  }) async {
    _setBusy(true);
    _errorMessage = null;

    try {
      final QRCode? qrCode = await _attendanceRepository.validateQrPayload(payload);
      if (qrCode == null) {
        _errorMessage = 'QR code is invalid or expired.';
        return false;
      }

      final AttendanceRecord record = await _attendanceRepository.markAttendance(
        studentId: studentId,
        scannedCode: qrCode,
      );
      _records.insert(0, record);
      notifyListeners();
      return true;
    } catch (_) {
      _errorMessage = 'Could not mark attendance.';
      return false;
    } finally {
      _setBusy(false);
    }
  }

  void _setBusy(bool value) {
    _isBusy = value;
    notifyListeners();
  }
}
