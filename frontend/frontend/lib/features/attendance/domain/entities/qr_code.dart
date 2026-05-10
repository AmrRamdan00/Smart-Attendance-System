class QRCode {
  const QRCode({
    required this.id,
    required this.lectureId,
    required this.lectureTitle,
    required this.createdAt,
    required this.expiresAt,
    required this.payload,
    required this.createdByInstructorId,
  });

  final String id;
  final String lectureId;
  final String lectureTitle;
  final DateTime createdAt;
  final DateTime expiresAt;
  final String payload;
  final String createdByInstructorId;

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}
