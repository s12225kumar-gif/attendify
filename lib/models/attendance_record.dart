import 'dart:convert';

class AttendanceRecord {
  final int? id;
  final int userId;
  final String teacherCode;
  final String attendanceDate;
  final String attendanceTime;
  final bool isSynced;
  final String createdAt;

  AttendanceRecord({
    this.id,
    required this.userId,
    required this.teacherCode,
    required this.attendanceDate,
    required this.attendanceTime,
    this.isSynced = false,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'teacher_code': teacherCode,
      'attendance_date': attendanceDate,
      'attendance_time': attendanceTime,
      'is_synced': isSynced ? 1 : 0,
      'created_at': createdAt,
    };
  }

  factory AttendanceRecord.fromMap(Map<String, dynamic> map) {
    return AttendanceRecord(
      id: map['id']?.toInt(),
      userId: map['user_id']?.toInt() ?? 0,
      teacherCode: map['teacher_code'] ?? '',
      attendanceDate: map['attendance_date'] ?? '',
      attendanceTime: map['attendance_time'] ?? '',
      isSynced: (map['is_synced'] ?? 0) == 1,
      createdAt: map['created_at'] ?? '',
    );
  }

  String toJson() => json.encode(toMap());

  factory AttendanceRecord.fromJson(String source) =>
      AttendanceRecord.fromMap(json.decode(source));

  AttendanceRecord copyWith({
    int? id,
    int? userId,
    String? teacherCode,
    String? attendanceDate,
    String? attendanceTime,
    bool? isSynced,
    String? createdAt,
  }) {
    return AttendanceRecord(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      teacherCode: teacherCode ?? this.teacherCode,
      attendanceDate: attendanceDate ?? this.attendanceDate,
      attendanceTime: attendanceTime ?? this.attendanceTime,
      isSynced: isSynced ?? this.isSynced,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'AttendanceRecord(id: $id, userId: $userId, teacherCode: $teacherCode, attendanceDate: $attendanceDate, attendanceTime: $attendanceTime, isSynced: $isSynced, createdAt: $createdAt)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is AttendanceRecord &&
        other.id == id &&
        other.userId == userId &&
        other.teacherCode == teacherCode &&
        other.attendanceDate == attendanceDate &&
        other.attendanceTime == attendanceTime &&
        other.isSynced == isSynced &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode {
    return id.hashCode ^
    userId.hashCode ^
    teacherCode.hashCode ^
    attendanceDate.hashCode ^
    attendanceTime.hashCode ^
    isSynced.hashCode ^
    createdAt.hashCode;
  }
}