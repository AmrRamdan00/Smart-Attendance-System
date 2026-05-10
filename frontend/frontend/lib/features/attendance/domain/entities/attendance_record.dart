class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.studentId,
    required this.lectureId,
    required this.lectureTitle,
    required this.checkInTime,
    required this.status,
    this.qrCodeId,
  });

  final String id;
  final String studentId;
  final String lectureId;
  final String lectureTitle;
  final DateTime checkInTime;
  final String status;
  final String? qrCodeId;
}
