import 'dart:async'; // 1. Added for periodic Timer capabilities
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../domain/entities/recent_scan_record.dart';
import '../../../shared/network/api_config.dart';
import '../../../shared/platform/url_opener.dart';
import 'providers/dashboard_provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // 2. Declare a tracker to manage background loop executions cleanly
  Timer? _pollingTimer;
  bool _scanCachePrimed = false;
  final Set<String> _seenScanKeys = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      // Load initial layout statistics instantly
      context.read<DashboardProvider>().loadDashboard();

      // 3. Fire up the background listener tracking system live loops
      _startPolling();
    });
  }

  void _startPolling() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      // Quietly query the database endpoint every 3 seconds to update lists dynamically
      context.read<DashboardProvider>().loadDashboard(showLoading: false);
    });
  }

  @override
  void dispose() {
    // 4. Terminate execution threads immediately to eliminate memory leaks
    _pollingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final DashboardProvider provider = context.watch<DashboardProvider>();
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 980;

    if (provider.currentInstructor != null && !provider.isLoading) {
      _maybeNotifyNewAttendanceScan(provider.recentRecords);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Instructor Dashboard')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _onStartSession(context),
        icon: const Icon(Icons.qr_code_rounded),
        label: const Text('Start New Session & Generate QR'),
      ),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: provider.loadDashboard,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  if (provider.currentInstructor == null)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                            'Please login as instructor from the login page.'),
                      ),
                    )
                  else
                    const SizedBox.shrink(),
                  Text(
                    'Welcome back, ${provider.currentInstructor?.name ?? 'Instructor'}',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Here is today\'s attendance overview.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 16),
                  _CoursePicker(
                    selectedCourseId: provider.selectedCourseId,
                    onChanged: (String? value) =>
                        context.read<DashboardProvider>().selectCourse(value),
                  ),
                  const SizedBox(height: 16),
                  _SummaryCards(isDesktop: isDesktop),
                  const SizedBox(height: 18),
                  _RecentAttendancePanel(isDesktop: isDesktop),
                  if (provider.errorMessage != null) ...<Widget>[
                    const SizedBox(height: 10),
                    Text(
                      provider.errorMessage!,
                      style:
                          TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Future<void> _onStartSession(BuildContext context) async {
    final DashboardProvider provider = context.read<DashboardProvider>();
    final String? instructorId = provider.currentInstructor?.id;
    final String? courseId = provider.selectedCourseId;
    if (instructorId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login as instructor first.')),
      );
      return;
    }
    if (courseId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select a course before generating QR.')),
      );
      return;
    }

    final bool ok = await provider.startNewSession(
      instructorId: instructorId,
      courseId: courseId,
    );
    if (!context.mounted) return;

    if (!ok || provider.activeSession == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not generate QR session.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _SessionQrSheet(),
    );
  }

  void _maybeNotifyNewAttendanceScan(List<RecentScanRecord> records) {
    if (!_scanCachePrimed) {
      _seenScanKeys
        ..clear()
        ..addAll(records.map(_scanKey));
      _scanCachePrimed = true;
      return;
    }

    final List<RecentScanRecord> newRecords = records
        .where((RecentScanRecord r) => !_seenScanKeys.contains(_scanKey(r)))
        .toList();
    if (newRecords.isEmpty) return;

    _seenScanKeys.addAll(newRecords.map(_scanKey));
    final RecentScanRecord mostRecent = newRecords.reduce(
      (RecentScanRecord a, RecentScanRecord b) =>
          a.timeScanned.isAfter(b.timeScanned) ? a : b,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Student ${mostRecent.studentId} is present'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    });
  }

  String _scanKey(RecentScanRecord record) {
    return '${record.studentId}|${record.timeScanned.toIso8601String()}';
  }
}

class _CoursePicker extends StatelessWidget {
  const _CoursePicker({
    required this.selectedCourseId,
    required this.onChanged,
  });

  final String? selectedCourseId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: <Widget>[
            const Icon(Icons.menu_book_rounded),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: selectedCourseId,
                decoration: const InputDecoration(
                  labelText: 'Selected Course',
                ),
                items: provider.courses
                    .map((c) => DropdownMenuItem<String>(
                          value: c.id,
                          child: Text(c.title),
                        ))
                    .toList(),
                onChanged: onChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCards extends StatelessWidget {
  const _SummaryCards({required this.isDesktop});

  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final cards = <_StatCardData>[
      _StatCardData(
        label: 'Total Students',
        value: provider.stats.totalStudents.toString(),
        icon: Icons.groups_rounded,
      ),
      _StatCardData(
        label: 'Present Today',
        value: provider.stats.presentToday.toString(),
        icon: Icons.how_to_reg_rounded,
      ),
      _StatCardData(
        label: 'Active Sessions',
        value: provider.stats.activeSessions.toString(),
        icon: Icons.qr_code_2_rounded,
      ),
    ];

    if (!isDesktop) {
      return Column(
        children: cards
            .map((c) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _StatCard(card: c),
                ))
            .toList(),
      );
    }

    return Row(
      children: cards
          .map((c) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: _StatCard(card: c),
                ),
              ))
          .toList(),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.card});

  final _StatCardData card;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: <Widget>[
            CircleAvatar(
              backgroundColor:
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              child:
                  Icon(card.icon, color: Theme.of(context).colorScheme.primary),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  card.value,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                Text(card.label),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCardData {
  const _StatCardData({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;
}

class _RecentAttendancePanel extends StatelessWidget {
  const _RecentAttendancePanel({required this.isDesktop});

  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    final List<RecentScanRecord> records =
        context.watch<DashboardProvider>().recentRecords;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Recent Attendance Scans',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            if (records.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('No attendance records yet.'),
              )
            else if (isDesktop)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const <DataColumn>[
                    DataColumn(label: Text('Student Name')),
                    DataColumn(label: Text('Student ID')),
                    DataColumn(label: Text('Time Scanned')),
                  ],
                  rows: records.map((RecentScanRecord record) {
                    return DataRow(
                      cells: <DataCell>[
                        DataCell(Text(record.studentName)),
                        DataCell(Text(record.studentId)),
                        DataCell(Text(_formatTime(record.timeScanned))),
                      ],
                    );
                  }).toList(),
                ),
              )
            else
              Column(
                children: records.map((RecentScanRecord record) {
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(record.studentName),
                    subtitle: Text(record.studentId),
                    trailing: Text(_formatTime(record.timeScanned)),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime value) {
    final DateTime local = value.toLocal();
    final String suffix = local.hour >= 12 ? 'PM' : 'AM';
    final int hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final String minute = local.minute.toString().padLeft(2, '0');
    final String second = local.second.toString().padLeft(2, '0');
    return '$hour12:$minute:$second $suffix';
  }
}

class _SessionQrSheet extends StatelessWidget {
  const _SessionQrSheet();

  @override
  Widget build(BuildContext context) {
    final DashboardProvider provider = context.watch<DashboardProvider>();
    final session = provider.activeSession;
    if (session == null) {
      return const AlertDialog(
        content: Text('No active session found.'),
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text('Session QR Generated',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            Text(session.lectureTitle,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            QrImageView(
              data: session.payload,
              size: 220,
              version: QrVersions.auto,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Theme.of(context).colorScheme.primaryContainer,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(Icons.timer_outlined, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    'Expires in ${provider.formattedRemaining}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SelectableText(
              session.payload,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                final String? instructorId = provider.currentInstructor?.id;
                if (instructorId == null || instructorId.isEmpty) {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      const SnackBar(
                        content: Text('Please login as instructor first.'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  return;
                }

                final String url =
                    '${ApiConfig.baseUrl}/instructors/$instructorId/sessions/${session.sessionId}/report.pdf';
                try {
                  openUrl(url);
                } catch (_) {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      const SnackBar(
                        content: Text('PDF download is supported on web.'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                }
              },
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('Download Attendance Report (PDF)'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }
}
