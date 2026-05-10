import '../../domain/entities/attendance_record.dart';

class AttendanceRecordModel extends AttendanceRecord {
  const AttendanceRecordModel({
    required super.id,
    required super.studentId,
    required super.lectureId,
    required super.lectureTitle,
    required super.checkInTime,
    required super.status,
    super.qrCodeId,
  });

  factory AttendanceRecordModel.fromJson(Map<String, dynamic> json) {
    return AttendanceRecordModel(
      id: json['id'] as String,
      studentId: json['studentId'] as String,
      lectureId: json['lectureId'] as String,
      lectureTitle: json['lectureTitle'] as String,
      checkInTime: DateTime.parse(json['checkInTime'] as String),
      status: json['status'] as String,
      qrCodeId: json['qrCodeId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'studentId': studentId,
      'lectureId': lectureId,
      'lectureTitle': lectureTitle,
      'checkInTime': checkInTime.toIso8601String(),
      'status': status,
      'qrCodeId': qrCodeId,
    };
  }
}
