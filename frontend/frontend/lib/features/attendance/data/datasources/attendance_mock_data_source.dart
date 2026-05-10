import 'dart:math';

import '../models/attendance_record_model.dart';
import '../models/qr_code_model.dart';

class AttendanceMockDataSource {
  AttendanceMockDataSource() {
    _seedData();
  }

  final List<QRCodeModel> _qrCodes = <QRCodeModel>[];
  final List<AttendanceRecordModel> _attendanceRecords = <AttendanceRecordModel>[];
  final Map<String, String> _studentNamesById = <String, String>{
    'STU1001': 'Ahmed Ali',
    'STU1002': 'Sara Hassan',
    'STU1003': 'Mariam Adel',
    'STU1004': 'Youssef Tarek',
  };
  final List<Map<String, dynamic>> _instructors = <Map<String, dynamic>>[
    <String, dynamic>{
      'id': 'INS001',
      'name': 'Dr. Samir Hassan',
      'email': 'samir.hassan@university.edu',
      'password': 'Inst@1001',
      'courses': <Map<String, String>>[
        <String, String>{'id': 'COURSE-SE', 'title': 'Software Engineering'},
        <String, String>{'id': 'COURSE-ALG', 'title': 'Algorithms'},
      ],
    },
    <String, dynamic>{
      'id': 'INS002',
      'name': 'Dr. Laila Omar',
      'email': 'laila.omar@university.edu',
      'password': 'Inst@1002',
      'courses': <Map<String, String>>[
        <String, String>{'id': 'COURSE-DB', 'title': 'Database Systems'},
      ],
    },
  ];

  /// Returns all currently known lecture QR codes.
  ///
  /// Keeping this method separate from repository code allows an easy swap to
  /// HTTP/FastAPI later without touching business rules.
  Future<List<QRCodeModel>> getLectureQrCodes() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return List<QRCodeModel>.from(_qrCodes);
  }

  /// Finds one QR code by its encoded payload.
  ///
  /// The payload emulates the value that will be read from `mobile_scanner`
  /// during web camera scanning.
  Future<QRCodeModel?> findQrCodeByPayload(String payload) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    try {
      return _qrCodes.firstWhere((code) => code.payload == payload);
    } catch (_) {
      return null;
    }
  }

  Future<List<AttendanceRecordModel>> getAttendanceHistory(String studentId) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return _attendanceRecords.where((record) => record.studentId == studentId).toList();
  }

  /// Simulates attendance write operation.
  ///
  /// In production this will become a POST request to FastAPI while keeping the
  /// same method contract for repository consumers.
  Future<AttendanceRecordModel> saveAttendance({
    required String studentId,
    required QRCodeModel qrCode,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));

    final AttendanceRecordModel newRecord = AttendanceRecordModel(
      id: 'ATT${_attendanceRecords.length + 1}',
      studentId: studentId,
      lectureId: qrCode.lectureId,
      lectureTitle: qrCode.lectureTitle,
      checkInTime: DateTime.now(),
      status: 'present',
      qrCodeId: qrCode.id,
    );

    _attendanceRecords.add(newRecord);
    return newRecord;
  }

  /// Validates scanned QR payload and writes attendance in one call.
  ///
  /// This mirrors the flow the frontend will use against FastAPI later:
  /// receive raw QR data from camera, verify it, then submit attendance.
  Future<AttendanceRecordModel> markAttendance(String qrData, String studentId) async {
    final QRCodeModel? qrCode = await findQrCodeByPayload(qrData);
    if (qrCode == null) {
      throw Exception('QR code is invalid.');
    }
    if (qrCode.isExpired) {
      throw Exception('QR code is expired.');
    }

    return saveAttendance(studentId: studentId, qrCode: qrCode);
  }

  /// Mock dashboard summary for instructor panel.
  Future<Map<String, dynamic>?> loginInstructor({
    required String instructorId,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    try {
      final Map<String, dynamic> instructor = _instructors.firstWhere(
        (Map<String, dynamic> row) =>
            row['id'] == instructorId && row['password'] == password,
      );
      return <String, dynamic>{
        'id': instructor['id'],
        'name': instructor['name'],
        'email': instructor['email'],
      };
    } catch (_) {
      return null;
    }
  }

  Future<List<Map<String, String>>> getInstructorCourses(String instructorId) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    try {
      final Map<String, dynamic> instructor = _instructors.firstWhere(
        (Map<String, dynamic> row) => row['id'] == instructorId,
      );
      return List<Map<String, String>>.from(
        (instructor['courses'] as List<dynamic>).map(
          (dynamic c) => Map<String, String>.from(c as Map),
        ),
      );
    } catch (_) {
      return <Map<String, String>>[];
    }
  }

  Future<Map<String, int>> getInstructorDashboardStats({
    required String instructorId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    final DateTime now = DateTime.now();
    final Set<String> instructorQrIds = _qrCodes
        .where((QRCodeModel q) => q.createdByInstructorId == instructorId)
        .map((QRCodeModel q) => q.id)
        .toSet();

    final int presentToday = _attendanceRecords
        .where(
          (AttendanceRecordModel r) =>
              instructorQrIds.contains(r.qrCodeId) &&
              r.checkInTime.year == now.year &&
              r.checkInTime.month == now.month &&
              r.checkInTime.day == now.day,
        )
        .map((AttendanceRecordModel r) => r.studentId)
        .toSet()
        .length;

    final int activeSessions = _qrCodes
        .where((QRCodeModel q) => q.createdByInstructorId == instructorId && !q.isExpired)
        .length;
    return <String, int>{
      'totalStudents': 120,
      'presentToday': presentToday,
      'activeSessions': activeSessions,
    };
  }

  /// Recent scans in a table-friendly format.
  Future<List<Map<String, dynamic>>> getRecentAttendanceScans({
    required String instructorId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final Set<String> instructorQrIds = _qrCodes
        .where((QRCodeModel q) => q.createdByInstructorId == instructorId)
        .map((QRCodeModel q) => q.id)
        .toSet();

    final List<AttendanceRecordModel> sorted = List<AttendanceRecordModel>.from(_attendanceRecords)
      ..retainWhere((AttendanceRecordModel record) => instructorQrIds.contains(record.qrCodeId))
      ..sort((a, b) => b.checkInTime.compareTo(a.checkInTime));

    return sorted.take(12).map((AttendanceRecordModel record) {
      return <String, dynamic>{
        'studentName': _studentNamesById[record.studentId] ?? 'Unknown Student',
        'studentId': record.studentId,
        'timeScanned': record.checkInTime,
      };
    }).toList();
  }

  /// Generates a fresh QR session payload for instructors.
  Future<QRCodeModel> generateSessionQr({
    required String instructorId,
    required String courseId,
    Duration validFor = const Duration(minutes: 5),
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final DateTime now = DateTime.now();
    final String sessionId = 'SES${now.millisecondsSinceEpoch}';
    final String hash = _randomToken(8);
    final List<Map<String, String>> courses = await getInstructorCourses(instructorId);
    final Map<String, String>? selectedCourse =
        courses.cast<Map<String, String>?>().firstWhere((c) => c?['id'] == courseId, orElse: () => null);
    if (selectedCourse == null) {
      throw Exception('Course not found for this instructor.');
    }
    final String lectureTitle = selectedCourse['title']!;

    final QRCodeModel newCode = QRCodeModel(
      id: 'QR${_qrCodes.length + 1}',
      lectureId: 'LEC-${lectureTitle.replaceAll(' ', '-').toUpperCase()}',
      lectureTitle: lectureTitle,
      createdAt: now,
      expiresAt: now.add(validFor),
      payload: 'session=$sessionId;lecture=$lectureTitle;token=$hash',
      createdByInstructorId: instructorId,
    );

    _qrCodes.insert(0, newCode);
    return newCode;
  }

  String _randomToken(int length) {
    const String charset = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final Random random = Random();
    return List<String>.generate(
      length,
      (_) => charset[random.nextInt(charset.length)],
    ).join();
  }

  void _seedData() {
    final DateTime now = DateTime.now();

    _qrCodes.addAll([
      QRCodeModel(
        id: 'QR001',
        lectureId: 'LEC-CS-401',
        lectureTitle: 'Software Engineering',
        createdAt: now.subtract(const Duration(minutes: 5)),
        expiresAt: now.add(const Duration(minutes: 20)),
        payload: 'lecture=LEC-CS-401;session=2026-05-06T08:00:00Z;token=abc123',
        createdByInstructorId: 'INS001',
      ),
      QRCodeModel(
        id: 'QR002',
        lectureId: 'LEC-IS-320',
        lectureTitle: 'Database Systems',
        createdAt: now.subtract(const Duration(minutes: 50)),
        expiresAt: now.subtract(const Duration(minutes: 5)),
        payload: 'lecture=LEC-IS-320;session=2026-05-06T07:00:00Z;token=expired',
        createdByInstructorId: 'INS002',
      ),
    ]);

    _attendanceRecords.add(
      AttendanceRecordModel(
        id: 'ATT0',
        studentId: 'STU1001',
        lectureId: 'LEC-CS-301',
        lectureTitle: 'Algorithms',
        checkInTime: now.subtract(const Duration(days: 1)),
        status: 'present',
        qrCodeId: 'QR_OLD_1',
      ),
    );
    _attendanceRecords.addAll([
      AttendanceRecordModel(
        id: 'ATT1',
        studentId: 'STU1002',
        lectureId: 'LEC-CS-401',
        lectureTitle: 'Software Engineering',
        checkInTime: now.subtract(const Duration(minutes: 12)),
        status: 'present',
        qrCodeId: 'QR001',
      ),
      AttendanceRecordModel(
        id: 'ATT2',
        studentId: 'STU1003',
        lectureId: 'LEC-CS-401',
        lectureTitle: 'Software Engineering',
        checkInTime: now.subtract(const Duration(minutes: 7)),
        status: 'present',
        qrCodeId: 'QR001',
      ),
    ]);
  }
}
