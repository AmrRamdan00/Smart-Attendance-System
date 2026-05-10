import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../auth/presentation/login_screen.dart';
import '../domain/repositories/attendance_repository.dart';
import 'providers/scanner_controller.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({
    required this.studentId,
    super.key,
  });

  final String studentId;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  late final MobileScannerController _cameraController;

  @override
  void initState() {
    super.initState();
    _cameraController = MobileScannerController(
      autoStart: false,
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
    );
  }

  @override
  void dispose() {
    _cameraController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ScannerController>(
      create: (BuildContext context) => ScannerController(
        attendanceRepository: context.read<AttendanceRepository>(),
        studentId: widget.studentId,
      )..startCamera(_cameraController),
      child: _ScannerView(cameraController: _cameraController),
    );
  }
}

class _ScannerView extends StatelessWidget {
  const _ScannerView({required this.cameraController});

  final MobileScannerController cameraController;

  @override
  Widget build(BuildContext context) {
    final ScannerController controller = context.watch<ScannerController>();
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Attendance QR'),
        centerTitle: true,
      ),
      body: controller.isCameraBlocked
          ? _CameraErrorView(
              message: controller.cameraErrorMessage ??
                  'Unable to access camera. Please try again.',
              onRetry: () => context
                  .read<ScannerController>()
                  .retryCameraAccess(cameraController),
            )
          : Stack(
              children: <Widget>[
                MobileScanner(
                  controller: cameraController,
                  onDetect: (BarcodeCapture capture) =>
                      _handleCapture(context: context, capture: capture),
                ),
                const _ScannerOverlay(),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    width: double.infinity,
                    color: Colors.black54,
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Center the session QR code inside the frame.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: Colors.white),
                    ),
                  ),
                ),
                if (controller.isVerifying) const _VerifyingOverlay(),
              ],
            ),
    );
  }

  Future<void> _handleCapture({
    required BuildContext context,
    required BarcodeCapture capture,
  }) async {
    final String? qrData = capture.barcodes.firstOrNull?.rawValue;
    if (qrData == null || qrData.isEmpty) {
      return;
    }

    final ScannerController controller = context.read<ScannerController>();
    final ScanResult result = await controller.verifyScannedQr(
      qrData: qrData,
      cameraController: cameraController,
    );

    if (!context.mounted || !result.isHandled) {
      return;
    }

    if (result.isSuccess) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext dialogContext) {
          return AlertDialog(
            icon: const Icon(Icons.check_circle, color: Colors.green, size: 36),
            title: const Text('Attendance Confirmed'),
            content: Text(result.message ?? 'Attendance marked successfully.'),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('OK'),
              ),
            ],
          );
        },
      );
      if (!context.mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (Route<dynamic> route) => false,
      );
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(result.message ?? 'Could not verify attendance.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.red.shade700,
        ),
      );
  }
}

class _CameraErrorView extends StatelessWidget {
  const _CameraErrorView({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.videocam_off_rounded,
                size: 56, color: Colors.redAccent),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry Camera Access'),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerifyingOverlay extends StatelessWidget {
  const _VerifyingOverlay();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Colors.black45,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text(
              'Verifying Attendance...',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannerOverlay extends StatelessWidget {
  const _ScannerOverlay();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (_, BoxConstraints constraints) {
          final double cutoutSize =
              (constraints.maxWidth < 420 ? constraints.maxWidth * 0.62 : 260)
                  .clamp(190, 300)
                  .toDouble();

          return CustomPaint(
            size: Size.infinite,
            painter: _ScannerOverlayPainter(cutoutSize: cutoutSize),
          );
        },
      ),
    );
  }
}

class _ScannerOverlayPainter extends CustomPainter {
  _ScannerOverlayPainter({required this.cutoutSize});

  final double cutoutSize;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint overlayPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.55);
    final Rect fullRect = Offset.zero & size;
    final Rect cutoutRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2 - 35),
      width: cutoutSize,
      height: cutoutSize,
    );

    final Path background = Path()..addRect(fullRect);
    final Path cutout = Path()
      ..addRRect(
        RRect.fromRectAndRadius(cutoutRect, const Radius.circular(18)),
      );
    final Path overlayPath =
        Path.combine(PathOperation.difference, background, cutout);
    canvas.drawPath(overlayPath, overlayPaint);

    final Paint borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawRRect(
      RRect.fromRectAndRadius(cutoutRect, const Radius.circular(18)),
      borderPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScannerOverlayPainter oldDelegate) {
    return oldDelegate.cutoutSize != cutoutSize;
  }
}
