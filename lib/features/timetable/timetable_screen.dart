import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'import_timetable_screen.dart';
import 'providers/timetable_providers.dart';
import '../attendance/providers/attendance_providers.dart';
import '../../../core/database/providers.dart';

class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key});

  @override
  ConsumerState<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends ConsumerState<TimetableScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<String> _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    final today = DateTime.now().weekday;
    _tabController = TabController(length: 7, vsync: this, initialIndex: today - 1);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Timetable'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep, color: Colors.red),
            tooltip: 'Clear Timetable',
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Clear Timetable?'),
                  content: const Text('This will delete all scheduled classes and their attendance records. Are you sure?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: Colors.red),
                      onPressed: () => Navigator.pop(context, true), 
                      child: const Text('Clear All'),
                    ),
                  ],
                ),
              );

              if (confirm == true && mounted) {
                final db = ref.read(databaseProvider);
                await db.transaction(() async {
                  await db.delete(db.attendanceRecords).go();
                  await db.delete(db.classSchedules).go();
                  // Optionally, we could delete courses here but they might have tasks linked.
                });
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Timetable cleared successfully!')));
                }
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.file_download),
            tooltip: 'Import ICS',
            onPressed: () {
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const ImportTimetableScreen(semesterId: 1), 
              ));
            },
          )
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: _days.map((day) => Tab(text: day)).toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: List.generate(7, (index) {
          return DayScheduleView(dayOfWeek: index + 1);
        }),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        child: const Icon(Icons.add),
      ),
    );
  }
}

class DayScheduleView extends ConsumerWidget {
  final int dayOfWeek;
  const DayScheduleView({super.key, required this.dayOfWeek});

  DateTime _dateForDayOfWeek(int targetDayOfWeek) {
    final now = DateTime.now();
    final daysDifference = targetDayOfWeek - now.weekday;
    return now.add(Duration(days: daysDifference));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classesAsync = ref.watch(classesForDayProvider(dayOfWeek));
    final targetDate = _dateForDayOfWeek(dayOfWeek);

    return classesAsync.when(
      data: (classes) {
        if (classes.isEmpty) {
          return const Center(child: Text('No classes scheduled for this day.'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: classes.length,
          itemBuilder: (context, index) {
            final classData = classes[index];
            final color = Color(int.parse(classData.course.colorHex));
            
            return Dismissible(
              key: Key('${classData.schedule.id}_${targetDate.toIso8601String()}'),
              background: Container(
                color: Colors.green,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: 20),
                child: const Icon(Icons.check, color: Colors.white),
              ),
              secondaryBackground: Container(
                color: Colors.red,
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                child: const Icon(Icons.close, color: Colors.white),
              ),
              confirmDismiss: (direction) async {
                final status = direction == DismissDirection.startToEnd ? 'Present' : 'Absent';
                await ref.read(attendanceNotifierProvider).markAttendance(classData.schedule.id, targetDate, status);
                
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Marked as $status')),
                  );
                }
                // Return false so the item doesn't get removed from the list view (it's still on the timetable)
                return false; 
              },
              child: Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 4,
                        height: 80,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              classData.course.name,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${classData.schedule.startTime} - ${classData.schedule.endTime}',
                              style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(height: 8),
                            if (classData.schedule.room != null && classData.schedule.room!.isNotEmpty)
                              Row(
                                children: [
                                  const Icon(Icons.location_on, size: 16, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Text(classData.schedule.room!, style: const TextStyle(color: Colors.grey)),
                                ],
                              ),
                            if (classData.schedule.instructor != null && classData.schedule.instructor!.isNotEmpty)
                              Row(
                                children: [
                                  const Icon(Icons.person, size: 16, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Text(classData.schedule.instructor!, style: const TextStyle(color: Colors.grey)),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('Error loading classes: $e')),
    );
  }
}
