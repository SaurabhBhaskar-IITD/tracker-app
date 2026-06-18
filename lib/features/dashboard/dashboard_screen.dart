import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../timetable/providers/timetable_providers.dart';
import '../tasks/providers/tasks_providers.dart';
import '../attendance/providers/attendance_analytics_provider.dart';

class DashboardScreen extends ConsumerWidget {
  final int semesterId;
  const DashboardScreen({super.key, required this.semesterId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = DateTime.now().weekday;
    final classesAsync = ref.watch(classesForDayProvider(today));
    final assignmentsAsync = ref.watch(upcomingAssignmentsProvider(semesterId));
    final statsAsync = ref.watch(attendanceAnalyticsProvider(semesterId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Semester Dashboard'),
        actions: [
          IconButton(icon: const Icon(Icons.notifications_none), onPressed: () {}),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildGreeting(),
            const SizedBox(height: 24),
            _buildSectionHeader('Today\'s Agenda'),
            _buildTodayClasses(classesAsync),
            const SizedBox(height: 24),
            _buildSectionHeader('Urgent Tasks'),
            _buildUrgentTasks(assignmentsAsync),
            const SizedBox(height: 24),
            _buildSectionHeader('Attendance Alerts'),
            _buildAttendanceAlerts(statsAsync),
          ],
        ),
      ),
    );
  }

  Widget _buildGreeting() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Welcome back,', style: TextStyle(fontSize: 16, color: Colors.grey)),
        Text('Ready to conquer the day?', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildTodayClasses(AsyncValue<List<ClassWithCourse>> classesAsync) {
    return classesAsync.when(
      data: (classes) {
        if (classes.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No classes today! Enjoy your day off.'),
            ),
          );
        }
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: classes.length,
          itemBuilder: (context, index) {
            final cls = classes[index];
            final color = Color(int.parse(cls.course.colorHex));
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(backgroundColor: color, radius: 8),
                title: Text(cls.course.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${cls.schedule.startTime} - ${cls.schedule.endTime} | ${cls.schedule.room ?? 'TBA'}'),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Text('Error: $e'),
    );
  }

  Widget _buildUrgentTasks(AsyncValue<List<AssignmentWithCourse>> assignmentsAsync) {
    return assignmentsAsync.when(
      data: (assignments) {
        final pending = assignments.where((a) => a.assignment.status != 'Completed').take(3).toList();
        if (pending.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('All caught up! No pending assignments.'),
            ),
          );
        }
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: pending.length,
          itemBuilder: (context, index) {
            final a = pending[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(a.assignment.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('Due: ${DateFormat('MMM dd').format(a.assignment.dueDate)}'),
                trailing: const Icon(Icons.warning, color: Colors.orange, size: 20),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Text('Error: $e'),
    );
  }

  Widget _buildAttendanceAlerts(AsyncValue<List<CourseAttendanceStats>> statsAsync) {
    return statsAsync.when(
      data: (stats) {
        final alerts = stats.where((s) => s.currentPercentage < s.targetPercentage).toList();
        if (alerts.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('You are meeting attendance targets for all courses!'),
            ),
          );
        }
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: alerts.length,
          itemBuilder: (context, index) {
            final alert = alerts[index];
            return Card(
              color: Colors.red.withOpacity(0.1),
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.crisis_alert, color: Colors.red),
                title: Text(alert.course.name, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                subtitle: Text('Current: ${alert.currentPercentage.toStringAsFixed(1)}% | Need ${alert.classesNeededToReachTarget} more classes'),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Text('Error: $e'),
    );
  }
}
