import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/attendance_record.dart';
import '../services/database_service.dart';
import '../services/api_service.dart';
import '../services/connectivity_service.dart';

class AttendanceProvider with ChangeNotifier {
  List<AttendanceRecord> _attendanceRecords = [];
  bool _isLoading = false;
  bool _isSyncing = false;
  int _unsyncedCount = 0;

  final DatabaseService _databaseService = DatabaseService();
  final ApiService _apiService = ApiService();
  final ConnectivityService _connectivityService = ConnectivityService();

  List<AttendanceRecord> get attendanceRecords => _attendanceRecords;
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  int get unsyncedCount => _unsyncedCount;

  AttendanceProvider() {
    _initializeConnectivityListener();
    _loadUnsyncedCount();
  }

  void _initializeConnectivityListener() {
    _connectivityService.connectivityStream.listen((ConnectivityResult result) {
      if (result != ConnectivityResult.none) {
        _autoSyncWhenOnline();
      }
    });
  }

  Future<void> _loadUnsyncedCount() async {
    try {
      final unsyncedRecords = await _databaseService.getUnsyncedRecords();
      _unsyncedCount = unsyncedRecords.length;
      notifyListeners();
    } catch (e) {
      print('Error loading unsynced count: $e');
    }
  }

  Future<String> markAttendance({
    required int userId,
    required String teacherCode,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Validate teacher code (optional - can work offline)
      bool isValidCode = true;
      try {
        if (await _connectivityService.isConnected()) {
          isValidCode = await _apiService.validateTeacherCode(teacherCode);
        }
      } catch (e) {
        print('Could not validate teacher code online: $e');
      }

      if (!isValidCode) {
        _isLoading = false;
        notifyListeners();
        return 'Invalid teacher code';
      }

      // Create attendance record
      final now = DateTime.now();
      final attendanceRecord = AttendanceRecord(
        userId: userId,
        teacherCode: teacherCode,
        attendanceDate: now.toIso8601String().split('T')[0], // YYYY-MM-DD
        attendanceTime: now.toIso8601String().split('T')[1].split('.')[0], // HH:MM:SS
        isSynced: false,
        createdAt: now.toIso8601String(),
      );

      // Save to local database
      final recordId = await _databaseService.insertAttendanceRecord(attendanceRecord);
      final savedRecord = attendanceRecord.copyWith(id: recordId);

      // Add to local list
      _attendanceRecords.insert(0, savedRecord);
      _unsyncedCount++;

      // Try to sync immediately if online
      if (await _connectivityService.isConnected()) {
        try {
          final syncSuccess = await _apiService.syncAttendanceRecord(savedRecord);
          if (syncSuccess) {
            await _databaseService.markRecordAsSynced(recordId);
            _attendanceRecords[0] = savedRecord.copyWith(isSynced: true);
            _unsyncedCount--;
          }
        } catch (e) {
          print('Could not sync immediately: $e');
        }
      }

      _isLoading = false;
      notifyListeners();
      return 'Attendance marked successfully';

    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Failed to mark attendance: $e';
    }
  }

  Future<void> loadUserAttendance(int userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _attendanceRecords = await _databaseService.getUserAttendanceRecords(userId);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      print('Error loading attendance records: $e');
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> syncPendingRecords() async {
    if (_isSyncing) return;

    _isSyncing = true;
    notifyListeners();

    try {
      if (!await _connectivityService.isConnected()) {
        _isSyncing = false;
        notifyListeners();
        return;
      }

      final unsyncedRecords = await _databaseService.getUnsyncedRecords();

      if (unsyncedRecords.isEmpty) {
        _isSyncing = false;
        notifyListeners();
        return;
      }

      // Try batch sync first
      try {
        final batchSyncSuccess = await _apiService.syncMultipleRecords(unsyncedRecords);
        if (batchSyncSuccess) {
          // Mark all as synced
          for (final record in unsyncedRecords) {
            if (record.id != null) {
              await _databaseService.markRecordAsSynced(record.id!);
            }
          }
          _unsyncedCount = 0;
        } else {
          // Fallback to individual sync
          await _syncIndividually(unsyncedRecords);
        }
      } catch (e) {
        // Fallback to individual sync
        await _syncIndividually(unsyncedRecords);
      }

      // Refresh the attendance list
      if (_attendanceRecords.isNotEmpty) {
        final userId = _attendanceRecords.first.userId;
        await loadUserAttendance(userId);
      }

    } catch (e) {
      print('Sync error: $e');
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _syncIndividually(List<AttendanceRecord> records) async {
    int syncedCount = 0;

    for (final record in records) {
      try {
        final syncSuccess = await _apiService.syncAttendanceRecord(record);
        if (syncSuccess && record.id != null) {
          await _databaseService.markRecordAsSynced(record.id!);
          syncedCount++;
        }
      } catch (e) {
        print('Individual sync error for record ${record.id}: $e');
      }
    }

    _unsyncedCount = records.length - syncedCount;
  }

  Future<void> _autoSyncWhenOnline() async {
    // Wait a bit to ensure stable connection
    await Future.delayed(Duration(seconds: 2));

    if (await _connectivityService.isConnected() && _unsyncedCount > 0) {
      await syncPendingRecords();
    }
  }

  void clearAttendanceRecords() {
    _attendanceRecords.clear();
    notifyListeners();
  }
}