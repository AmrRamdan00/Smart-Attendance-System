import '../../domain/entities/qr_code.dart';

class QRCodeModel extends QRCode {
  const QRCodeModel({
    required super.id,
    required super.lectureId,
    required super.lectureTitle,
    required super.createdAt,
    required super.expiresAt,
    required super.payload,
    required super.createdByInstructorId,
  });

  factory QRCodeModel.fromJson(Map<String, dynamic> json) {
    return QRCodeModel(
      id: json['id'] as String,
      lectureId: json['lectureId'] as String,
      lectureTitle: json['lectureTitle'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      expiresAt: DateTime.parse(json['expiresAt'] as String),
      payload: json['payload'] as String,
      createdByInstructorId: json['createdByInstructorId'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'lectureId': lectureId,
      'lectureTitle': lectureTitle,
      'createdAt': createdAt.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
      'payload': payload,
      'createdByInstructorId': createdByInstructorId,
    };
  }
}
