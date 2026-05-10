class RecentScanRecord {
  const RecentScanRecord({
    required this.studentName,
    required this.studentId,
    required this.timeScanned,
  });

  final String studentName;
  final String studentId;
  final DateTime timeScanned;
}
