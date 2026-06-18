import 'package:drift/drift.dart';

class Semesters extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime()();
  RealColumn get requiredAttendancePct => real().withDefault(const Constant(75.0))();
  TextColumn get institutionName => text().nullable()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
}

class Courses extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get semesterId => integer().references(Semesters, #id)();
  TextColumn get name => text()();
  TextColumn get code => text()();
  IntColumn get credits => integer().withDefault(const Constant(3))();
  TextColumn get colorHex => text()();
}

class ClassSchedules extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get courseId => integer().references(Courses, #id)();
  IntColumn get dayOfWeek => integer()(); // 1 = Monday, 7 = Sunday
  TextColumn get startTime => text()(); // format: "HH:mm"
  TextColumn get endTime => text()(); // format: "HH:mm"
  TextColumn get room => text().nullable()();
  TextColumn get instructor => text().nullable()();
}

class AttendanceRecords extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get classScheduleId => integer().references(ClassSchedules, #id)();
  DateTimeColumn get date => dateTime()();
  TextColumn get status => text()(); // 'Present', 'Absent', 'Cancelled', 'Holiday'
}

class Assignments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get courseId => integer().references(Courses, #id)();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  DateTimeColumn get dueDate => dateTime()();
  TextColumn get priority => text()(); // 'Low', 'Medium', 'High'
  TextColumn get status => text().withDefault(const Constant('NotStarted'))(); 
  BoolColumn get isExam => boolean().withDefault(const Constant(false))();
}

class Assessments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get courseId => integer().references(Courses, #id)();
  TextColumn get name => text()();
  RealColumn get maxMarks => real()();
  RealColumn get obtainedMarks => real().nullable()();
  RealColumn get weightagePct => real()();
}

class AppSettings extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get themeMode => text().withDefault(const Constant('system'))();
  BoolColumn get notificationsEnabled => boolean().withDefault(const Constant(true))();
  RealColumn get defaultAttendanceTarget => real().withDefault(const Constant(75.0))();
}
