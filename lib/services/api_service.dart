import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/attendance_record.dart';
import '../models/user.dart';

class ApiService {
  static const String baseUrl = 'https://your-api-endpoint.com/api';

  // Replace with your actual API endpoint
  static const String syncAttendanceUrl = '$baseUrl/attendance/sync';
  static const String registerUserUrl = '$baseUrl/users/register';
  static const String loginUserUrl = '$baseUrl/users/login';

  Future<bool> syncAttendanceRecord(AttendanceRecord record) async {
    try {
      final response = await http.post(
        Uri.parse(syncAttendanceUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(record.toMap()),
      );

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('Sync error: $e');
      return false;
    }
  }

  Future<bool> syncMultipleRecords(List<AttendanceRecord> records) async {
    try {
      final response = await http.post(
        Uri.parse('$syncAttendanceUrl/batch'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'records': records.map((r) => r.toMap()).toList(),
        }),
      );

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('Batch sync error: $e');
      return false;
    }
  }

  Future<bool> registerUser(User user) async {
    try {
      final response = await http.post(
        Uri.parse(registerUserUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(user.toMap()),
      );

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('Registration error: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>?> loginUser(String username, String biometricId) async {
    try {
      final response = await http.post(
        Uri.parse(loginUserUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'username': username,
          'biometric_id': biometricId,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print('Login error: $e');
      return null;
    }
  }

  Future<bool> validateTeacherCode(String teacherCode) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/teacher/validate/$teacherCode'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Teacher code validation error: $e');
      return false;
    }
  }
}