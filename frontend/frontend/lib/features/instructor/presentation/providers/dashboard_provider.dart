import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/dashboard_stats.dart';
import '../../domain/entities/instructor_course.dart';
import '../../domain/entities/instructor_profile.dart';
import '../../domain/entities/instructor_session_qr.dart';
import '../../domain/entities/recent_scan_record.dart';
import '../../domain/repositories/instructor_repository.dart';

class DashboardProvider extends ChangeNotifier {
  DashboardProvider(this._repository);

  final InstructorRepository _repository;

  bool _isLoading = false;
  String? _errorMessage;
  DashboardStats _stats = const DashboardStats(
    totalStudents: 0,
    presentToday: 0,
    activeSessions: 0,
  );
  List<RecentScanRecord> _recentRecords = const <RecentScanRecord>[];
  InstructorSessionQr? _activeSession;
  InstructorProfile? _currentInstructor;
  List<InstructorCourse> _courses = const <InstructorCourse>[];
  String? _selectedCourseId;
  Duration _timeRemaining = Duration.zero;
  Timer? _countdownTimer;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DashboardStats get stats => _stats;
  List<RecentScanRecord> get recentRecords => _recentRecords;
  InstructorSessionQr? get activeSession => _activeSession;
  InstructorProfile? get currentInstructor => _currentInstructor;
  List<InstructorCourse> get courses => _courses;
  String? get selectedCourseId => _selectedCourseId;
  Duration get timeRemaining => _timeRemaining;

  Future<bool> loginInstructor({
    required String instructorId,
    required String password,
  }) async {
    _errorMessage = null;
    final InstructorProfile? profile =
        await _repository.login(instructorId, password);
    if (profile == null) {
      _errorMessage = 'Invalid instructor credentials.';
      notifyListeners();
      return false;
    }

    _currentInstructor = profile;
    _courses = await _repository.getCourses(profile.id);
    _selectedCourseId = _courses.isNotEmpty ? _courses.first.id : null;
    notifyListeners();
    await loadDashboard();
    return true;
  }

  void selectCourse(String? courseId) {
    _selectedCourseId = courseId;
    notifyListeners();
  }

  Future<void> loadDashboard({bool showLoading = true}) async {
    final InstructorProfile? instructor = _currentInstructor;
    if (instructor == null) {
      _errorMessage = 'Please login as instructor first.';
      notifyListeners();
      return;
    }

    if (showLoading) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    } else {
      _errorMessage = null;
    }

    try {
      final results = await Future.wait<dynamic>([
        _repository.getDashboardStats(instructor.id),
        _repository.getRecentAttendanceRecords(instructor.id),
      ]);

      _stats = results[0] as DashboardStats;
      _recentRecords = results[1] as List<RecentScanRecord>;
    } catch (_) {
      _errorMessage = 'Failed to load dashboard data.';
    } finally {
      if (showLoading) {
        _isLoading = false;
      }
      notifyListeners();
    }
  }

  Future<bool> startNewSession({
    required String instructorId,
    required String courseId,
  }) async {
    try {
      _activeSession = await _repository.generateSessionQr(
        instructorId: instructorId,
        courseId: courseId,
      );
      _startCountdown();
      await loadDashboard();
      return true;
    } catch (_) {
      _errorMessage = 'Could not generate QR session.';
      notifyListeners();
      return false;
    }
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _updateRemaining();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateRemaining();
    });
  }

  void _updateRemaining() {
    final InstructorSessionQr? session = _activeSession;
    if (session == null) {
      _timeRemaining = Duration.zero;
      notifyListeners();
      return;
    }

    final Duration remaining = session.expiresAt.difference(DateTime.now());
    if (remaining.isNegative || remaining == Duration.zero) {
      _timeRemaining = Duration.zero;
      _countdownTimer?.cancel();
    } else {
      _timeRemaining = remaining;
    }
    notifyListeners();
  }

  String get formattedRemaining {
    final int minutes = _timeRemaining.inMinutes.remainder(60);
    final int seconds = _timeRemaining.inSeconds.remainder(60);
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }
}
