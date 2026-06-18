import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers/attendance_analytics_provider.dart';

class AttendanceScreen extends ConsumerWidget {
  final int semesterId;
  const AttendanceScreen({super.key, required this.semesterId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(attendanceAnalyticsProvider(semesterId));

    return Scaffold(
      appBar: AppBar(title: const Text('Attendance Analytics')),
      body: statsAsync.when(
        data: (stats) {
          if (stats.isEmpty) {
            return const Center(child: Text('No courses found for this semester.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: stats.length,
            itemBuilder: (context, index) {
              final stat = stats[index];
              return _buildAttendanceCard(stat);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error loading stats: $e')),
      ),
    );
  }

  Widget _buildAttendanceCard(CourseAttendanceStats stat) {
    final currentPct = stat.currentPercentage;
    final targetPct = stat.targetPercentage;
    
    Color indicatorColor;
    if (currentPct >= targetPct) {
      indicatorColor = Colors.green;
    } else if (currentPct >= targetPct - 5) {
      indicatorColor = Colors.orange;
    } else {
      indicatorColor = Colors.red;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    stat.course.name,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  '${currentPct.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontSize: 20, 
                    fontWeight: FontWeight.bold,
                    color: indicatorColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: currentPct / 100,
              backgroundColor: Colors.grey.withOpacity(0.2),
              color: indicatorColor,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildStatColumn('Present', stat.present.toString(), Colors.green),
                _buildStatColumn('Absent', stat.absent.toString(), Colors.red),
                _buildStatColumn('Cancelled', stat.cancelled.toString(), Colors.grey),
                _buildStatColumn('Total', stat.totalRecorded.toString(), Colors.white),
              ],
            ),
            const Divider(height: 32),
            if (currentPct >= targetPct) 
              Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text('You can safely skip ${stat.classesToSkipSafely} classes.')),
                ],
              )
            else 
              Row(
                children: [
                  const Icon(Icons.warning, color: Colors.red, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Attend next ${stat.classesNeededToReachTarget} classes to reach target.')),
                ],
              )
          ],
        ),
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}
