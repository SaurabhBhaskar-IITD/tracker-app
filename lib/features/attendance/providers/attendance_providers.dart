import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as d;
import '../../../core/database/database.dart';
import '../../../core/database/providers.dart';

final attendanceNotifierProvider = Provider<AttendanceNotifier>((ref) {
  return AttendanceNotifier(ref.watch(databaseProvider));
});

class AttendanceNotifier {
  final AppDatabase db;
  AttendanceNotifier(this.db);

  Future<void> markAttendance(int classScheduleId, DateTime date, String status) async {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    
    final existing = await (db.select(db.attendanceRecords)
          ..where((t) => t.classScheduleId.equals(classScheduleId))
          ..where((t) => t.date.equals(normalizedDate)))
        .getSingleOrNull();

    if (existing != null) {
      await db.update(db.attendanceRecords).replace(
        existing.copyWith(status: status)
      );
    } else {
      await db.into(db.attendanceRecords).insert(
        AttendanceRecordsCompanion(
          classScheduleId: d.Value(classScheduleId),
          date: d.Value(normalizedDate),
          status: d.Value(status),
        )
      );
    }
  }
}
