import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as d;
import '../../../core/database/database.dart';
import '../../../core/database/providers.dart';

class AssignmentWithCourse {
  final Assignment assignment;
  final Course course;

  AssignmentWithCourse(this.assignment, this.course);
}

final upcomingAssignmentsProvider = StreamProvider.family<List<AssignmentWithCourse>, int>((ref, semesterId) {
  final db = ref.watch(databaseProvider);
  
  final query = db.select(db.assignments).join([
    d.innerJoin(db.courses, db.courses.id.equalsExp(db.assignments.courseId)),
  ])..where(db.courses.semesterId.equals(semesterId))
    ..orderBy([d.OrderingTerm.asc(db.assignments.dueDate)]);

  return query.watch().map((rows) {
    return rows.map((row) {
      return AssignmentWithCourse(
        row.readTable(db.assignments),
        row.readTable(db.courses),
      );
    }).toList();
  });
});

class AssessmentWithCourse {
  final Assessment assessment;
  final Course course;

  AssessmentWithCourse(this.assessment, this.course);
}

final assessmentsProvider = StreamProvider.family<List<AssessmentWithCourse>, int>((ref, semesterId) {
  final db = ref.watch(databaseProvider);
  
  final query = db.select(db.assessments).join([
    d.innerJoin(db.courses, db.courses.id.equalsExp(db.assessments.courseId)),
  ])..where(db.courses.semesterId.equals(semesterId));

  return query.watch().map((rows) {
    return rows.map((row) {
      return AssessmentWithCourse(
        row.readTable(db.assessments),
        row.readTable(db.courses),
      );
    }).toList();
  });
});

final taskActionsProvider = Provider<TaskActions>((ref) {
  return TaskActions(ref.watch(databaseProvider));
});

class TaskActions {
  final AppDatabase db;
  TaskActions(this.db);

  Future<void> addAssignment({
    required int courseId,
    required String title,
    String? description,
    required DateTime dueDate,
  }) async {
    await db.into(db.assignments).insert(AssignmentsCompanion(
      courseId: d.Value(courseId),
      title: d.Value(title),
      description: d.Value(description),
      dueDate: d.Value(dueDate),
      priority: const d.Value('Medium'),
      status: const d.Value('NotStarted'),
    ));
  }

  Future<void> toggleAssignmentCompletion(int assignmentId, bool isCompleted) async {
    await (db.update(db.assignments)..where((a) => a.id.equals(assignmentId)))
        .write(AssignmentsCompanion(status: d.Value(isCompleted ? 'Completed' : 'NotStarted')));
  }

  Future<void> addAssessment({
    required int courseId,
    required String name,
    required double weightPercentage,
    required double scoreReceived,
    required double totalPossibleScore,
  }) async {
    await db.into(db.assessments).insert(AssessmentsCompanion(
      courseId: d.Value(courseId),
      name: d.Value(name),
      weightagePct: d.Value(weightPercentage),
      obtainedMarks: d.Value(scoreReceived),
      maxMarks: d.Value(totalPossibleScore),
    ));
  }
}
