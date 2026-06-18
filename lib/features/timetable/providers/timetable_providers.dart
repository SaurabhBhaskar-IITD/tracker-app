import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';
import '../../../core/database/database.dart';
import '../../../core/database/providers.dart';

class ClassWithCourse {
  final ClassSchedule schedule;
  final Course course;

  ClassWithCourse(this.schedule, this.course);
}

final classesForDayProvider = StreamProvider.family<List<ClassWithCourse>, int>((ref, dayOfWeek) {
  final db = ref.watch(databaseProvider);
  
  final query = db.select(db.classSchedules).join([
    innerJoin(db.courses, db.courses.id.equalsExp(db.classSchedules.courseId)),
  ])..where(db.classSchedules.dayOfWeek.equals(dayOfWeek))
    ..orderBy([OrderingTerm.asc(db.classSchedules.startTime)]);

  return query.watch().map((rows) {
    return rows.map((row) {
      return ClassWithCourse(
        row.readTable(db.classSchedules),
        row.readTable(db.courses),
      );
    }).toList();
  });
});
