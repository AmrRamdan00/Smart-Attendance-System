import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../domain/entities/qr_code.dart';
import '../domain/repositories/attendance_repository.dart';

class MockQrGeneratorScreen extends StatelessWidget {
  const MockQrGeneratorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<QRCode>>(
      future: context.read<AttendanceRepository>().getLectureQrCodes(),
      builder: (BuildContext context, AsyncSnapshot<List<QRCode>> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(title: const Text('Mock QR Generator')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Mock QR Generator')),
            body: const Center(
              child: Text('Could not load mock QR codes.'),
            ),
          );
        }

        final List<QRCode> qrCodes = snapshot.data ?? <QRCode>[];
        return Scaffold(
          appBar: AppBar(title: const Text('Mock QR Generator')),
          body: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: qrCodes.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (BuildContext context, int index) {
              final QRCode qrCode = qrCodes[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        qrCode.lectureTitle,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text('Lecture ID: ${qrCode.lectureId}'),
                      const SizedBox(height: 8),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        runSpacing: 8,
                        children: <Widget>[
                          QrImageView(
                            data: qrCode.payload,
                            size: 130,
                            eyeStyle: const QrEyeStyle(
                              eyeShape: QrEyeShape.square,
                              color: Colors.black,
                            ),
                            dataModuleStyle: const QrDataModuleStyle(
                              dataModuleShape: QrDataModuleShape.square,
                              color: Colors.black,
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Chip(
                                label: Text(
                                  qrCode.isExpired ? 'Expired' : 'Active',
                                ),
                                backgroundColor: qrCode.isExpired
                                    ? Colors.red.shade100
                                    : Colors.green.shade100,
                              ),
                              SizedBox(
                                width: 210,
                                child: SelectableText(
                                  qrCode.payload,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: () => Navigator.of(context).pop(qrCode.payload),
                        icon: const Icon(Icons.play_circle_outline_rounded),
                        label: const Text('Test This QR Now'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
