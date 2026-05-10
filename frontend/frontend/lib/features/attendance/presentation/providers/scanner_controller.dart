import 'package:flutter/foundation.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../domain/repositories/attendance_repository.dart';
import '../../../../shared/platform/secure_context_info.dart';

class ScannerController extends ChangeNotifier {
  ScannerController({
    required AttendanceRepository attendanceRepository,
    required String studentId,
  })  : _attendanceRepository = attendanceRepository,
        _studentId = studentId;

  final AttendanceRepository _attendanceRepository;
  final String _studentId;

  bool _isVerifying = false;
  bool _isCameraBlocked = false;
  bool _isScanLocked = false;
  String? _cameraErrorMessage;

  bool get isVerifying => _isVerifying;
  bool get isCameraBlocked => _isCameraBlocked;
  String? get cameraErrorMessage => _cameraErrorMessage;

  Future<void> startCamera(MobileScannerController cameraController) async {
    _cameraErrorMessage = null;
    _isCameraBlocked = false;
    notifyListeners();

    if (kIsWeb) {
      final SecureContextInfo info = SecureContextInfo.current();
      if (!info.isSecureContext) {
        _isCameraBlocked = true;
        _cameraErrorMessage =
            'Camera won\'t work on this URL because the browser requires a secure origin.\n'
            'Open the app on HTTPS or on localhost, then retry.\n'
            'Current origin: ${info.origin ?? 'unknown'}';
        notifyListeners();
        return;
      }
    }

    try {
      await cameraController.start();
    } catch (error) {
      final String message = error.toString().toLowerCase();

      // On web, `MobileScanner` can already be running when widget/engine
      // initializes camera automatically. Treat this as a healthy state.
      if (message.contains('already started')) {
        _isCameraBlocked = false;
        _cameraErrorMessage = null;
        notifyListeners();
        return;
      }

      _isCameraBlocked = true;
      _cameraErrorMessage = _friendlyCameraError(error);
      notifyListeners();
    }
  }

  Future<void> retryCameraAccess(
      MobileScannerController cameraController) async {
    _isScanLocked = false;
    _isVerifying = false;
    notifyListeners();
    await startCamera(cameraController);
  }

  Future<ScanResult> verifyScannedQr({
    required String qrData,
    required MobileScannerController cameraController,
  }) async {
    if (_isScanLocked || _isVerifying) {
      return const ScanResult.ignored();
    }

    _isScanLocked = true;
    _isVerifying = true;
    notifyListeners();

    await cameraController.stop();

    try {
      await _attendanceRepository.markAttendanceFromQrData(
        qrData: qrData,
        studentId: _studentId,
      );
      _isVerifying = false;
      notifyListeners();
      return const ScanResult.success('Attendance marked successfully.');
    } catch (error) {
      _isVerifying = false;
      _isScanLocked = false;
      notifyListeners();

      await startCamera(cameraController);
      return ScanResult.failure(
          error.toString().replaceFirst('Exception: ', ''));
    }
  }

  String _friendlyCameraError(Object error) {
    final String rawMessage = error.toString();
    final String lower = rawMessage.toLowerCase();

    if (lower.contains('permission') || lower.contains('denied')) {
      return 'Camera permission is denied. Allow camera access in your browser settings, then retry.';
    }
    if (lower.contains('secure context') ||
        lower.contains('https') ||
        lower.contains('insecure')) {
      return 'Camera requires a secure origin. Run the app on localhost or HTTPS and try again.';
    }
    if (lower.contains('notfound') || lower.contains('no camera')) {
      return 'No camera device was found. Connect a camera and retry.';
    }
    return 'Could not start camera. Details: $rawMessage';
  }
}

class ScanResult {
  const ScanResult._({
    required this.isHandled,
    required this.isSuccess,
    this.message,
  });

  const ScanResult.success(String message)
      : this._(isHandled: true, isSuccess: true, message: message);

  const ScanResult.failure(String message)
      : this._(isHandled: true, isSuccess: false, message: message);

  const ScanResult.ignored() : this._(isHandled: false, isSuccess: false);

  final bool isHandled;
  final bool isSuccess;
  final String? message;
}
