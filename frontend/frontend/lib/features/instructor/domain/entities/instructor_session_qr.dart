class InstructorSessionQr {
  const InstructorSessionQr({
    required this.sessionId,
    required this.lectureTitle,
    required this.payload,
    required this.expiresAt,
  });

  final String sessionId;
  final String lectureTitle;
  final String payload;
  final DateTime expiresAt;
}
