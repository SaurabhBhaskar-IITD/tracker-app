import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';
import '../../../core/database/database.dart';
import '../../../core/database/providers.dart';

class CourseAttendanceStats {
  final Course course;
  final int totalRecorded;
  final int present;
  final int absent;
  final int cancelled;
  final double targetPercentage;

  CourseAttendanceStats({
    required this.course,
    required this.totalRecorded,
    required this.present,
    required this.absent,
    required this.cancelled,
    required this.targetPercentage,
  });

  double get currentPercentage {
    final effectiveTotal = totalRecorded - cancelled;
    if (effectiveTotal <= 0) return 100.0;
    return (present / effectiveTotal) * 100;
  }

  int get classesToSkipSafely {
    final effectiveTotal = totalRecorded - cancelled;
    if (effectiveTotal == 0) return 0;
    final maxTotalForTarget = (present * 100) / targetPercentage;
    final allowedSkips = maxTotalForTarget - effectiveTotal;
    return allowedSkips > 0 ? allowedSkips.floor() : 0;
  }

  int get classesNeededToReachTarget {
    if (currentPercentage >= targetPercentage) return 0;
    if (targetPercentage >= 100) return -1; 
    
    final effectiveTotal = totalRecorded - cancelled;
    final y = (targetPercentage * effectiveTotal - present * 100) / (100 - targetPercentage);
    return y.ceil();
  }
}

final attendanceAnalyticsProvider = StreamProvider.family<List<CourseAttendanceStats>, int>((ref, semesterId) {
  final db = ref.watch(databaseProvider);

  // We need to fetch all courses for the semester, and then for each course count the attendance records
  final query = db.select(db.courses)..where((c) => c.semesterId.equals(semesterId));

  return query.watch().asyncMap((courses) async {
    final List<CourseAttendanceStats> statsList = [];
    
    // Get the target percentage from the semester
    final semester = await (db.select(db.semesters)..where((s) => s.id.equals(semesterId))).getSingle();

    for (var course in courses) {
      // Find all class schedules for this course
      final schedules = await (db.select(db.classSchedules)..where((cs) => cs.courseId.equals(course.id))).get();
      final scheduleIds = schedules.map((s) => s.id).toList();

      if (scheduleIds.isEmpty) {
        statsList.add(CourseAttendanceStats(
          course: course,
          totalRecorded: 0,
          present: 0,
          absent: 0,
          cancelled: 0,
          targetPercentage: semester.requiredAttendancePct,
        ));
        continue;
      }

      // Find all attendance records for these schedules
      final records = await (db.select(db.attendanceRecords)
        ..where((ar) => ar.classScheduleId.isIn(scheduleIds))).get();

      int present = 0;
      int absent = 0;
      int cancelled = 0;

      for (var r in records) {
        if (r.status == 'Present') present++;
        else if (r.status == 'Absent') absent++;
        else if (r.status == 'Cancelled' || r.status == 'Holiday') cancelled++;
      }

      statsList.add(CourseAttendanceStats(
        course: course,
        totalRecorded: records.length,
        present: present,
        absent: absent,
        cancelled: cancelled,
        targetPercentage: semester.requiredAttendancePct,
      ));
    }

    return statsList;
  });
});
