import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:drift/drift.dart' hide Column;
import 'providers/tasks_providers.dart';
import '../../core/database/providers.dart';

class TasksScreen extends ConsumerStatefulWidget {
  final int semesterId;
  const TasksScreen({super.key, required this.semesterId});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _showAddAssignmentDialog() async {
    final db = ref.read(databaseProvider);
    final courses = await (db.select(db.courses)..where((c) => c.semesterId.equals(widget.semesterId))).get();
    
    if (courses.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please add a course first.')));
      }
      return;
    }

    int? selectedCourseId = courses.first.id;
    final titleController = TextEditingController();
    final descController = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Add Assignment'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<int>(
                      value: selectedCourseId,
                      items: courses.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                      onChanged: (val) => setState(() => selectedCourseId = val),
                      decoration: const InputDecoration(labelText: 'Course'),
                    ),
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(labelText: 'Title'),
                    ),
                    TextField(
                      controller: descController,
                      decoration: const InputDecoration(labelText: 'Description (Optional)'),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Text('Due: ${DateFormat('MMM dd, yyyy').format(selectedDate)}'),
                        ),
                        TextButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) {
                              setState(() => selectedDate = picked);
                            }
                          },
                          child: const Text('Change'),
                        )
                      ],
                    )
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                FilledButton(
                  onPressed: () {
                    if (titleController.text.isNotEmpty && selectedCourseId != null) {
                      ref.read(taskActionsProvider).addAssignment(
                        courseId: selectedCourseId!,
                        title: titleController.text,
                        description: descController.text.isEmpty ? null : descController.text,
                        dueDate: selectedDate,
                      );
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('Add'),
                )
              ],
            );
          }
        );
      }
    );
  }

  Future<void> _showAddGradeDialog() async {
    final db = ref.read(databaseProvider);
    final courses = await (db.select(db.courses)..where((c) => c.semesterId.equals(widget.semesterId))).get();
    
    if (courses.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please add a course first.')));
      }
      return;
    }

    int? selectedCourseId = courses.first.id;
    final nameController = TextEditingController();
    final weightController = TextEditingController();
    final scoreController = TextEditingController();
    final maxScoreController = TextEditingController();

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Add Grade'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<int>(
                      value: selectedCourseId,
                      items: courses.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                      onChanged: (val) => setState(() => selectedCourseId = val),
                      decoration: const InputDecoration(labelText: 'Course'),
                    ),
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'Assessment Name (e.g. Midterm)'),
                    ),
                    TextField(
                      controller: weightController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Weight % (e.g. 20)'),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: scoreController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Score Received'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: maxScoreController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Max Score'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                FilledButton(
                  onPressed: () {
                    final weight = double.tryParse(weightController.text);
                    final score = double.tryParse(scoreController.text);
                    final max = double.tryParse(maxScoreController.text);

                    if (nameController.text.isNotEmpty && selectedCourseId != null && weight != null && score != null && max != null) {
                      ref.read(taskActionsProvider).addAssessment(
                        courseId: selectedCourseId!,
                        name: nameController.text,
                        weightPercentage: weight,
                        scoreReceived: score,
                        totalPossibleScore: max,
                      );
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('Add'),
                )
              ],
            );
          }
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks & Grades'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Assignments'),
            Tab(text: 'Grades'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          AssignmentsView(semesterId: widget.semesterId),
          GradesView(semesterId: widget.semesterId),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (_tabController.index == 0) {
            _showAddAssignmentDialog();
          } else {
            _showAddGradeDialog();
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class AssignmentsView extends ConsumerWidget {
  final int semesterId;
  const AssignmentsView({super.key, required this.semesterId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignmentsAsync = ref.watch(upcomingAssignmentsProvider(semesterId));

    return assignmentsAsync.when(
      data: (assignments) {
        if (assignments.isEmpty) {
          return const Center(child: Text('No upcoming assignments! 🎉'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: assignments.length,
          itemBuilder: (context, index) {
            final item = assignments[index];
            final color = Color(int.parse(item.course.colorHex));
            final isCompleted = item.assignment.status == 'Completed';
            final isOverdue = item.assignment.dueDate.isBefore(DateTime.now()) && !isCompleted;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              clipBehavior: Clip.antiAlias,
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Container(width: 8, color: color),
                    Expanded(
                      child: ListTile(
                        title: Text(
                          item.assignment.title,
                          style: TextStyle(
                            decoration: isCompleted ? TextDecoration.lineThrough : null,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(item.course.name),
                            Text(
                              'Due: ${DateFormat('MMM dd, yyyy - hh:mm a').format(item.assignment.dueDate)}',
                              style: TextStyle(color: isOverdue ? Colors.red : Colors.grey),
                            ),
                          ],
                        ),
                        trailing: Checkbox(
                          value: isCompleted,
                          activeColor: color,
                          onChanged: (val) {
                            if (val != null) {
                              ref.read(taskActionsProvider).toggleAssignmentCompletion(item.assignment.id, val);
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('Error: $e')),
    );
  }
}

class GradesView extends ConsumerWidget {
  final int semesterId;
  const GradesView({super.key, required this.semesterId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assessmentsAsync = ref.watch(assessmentsProvider(semesterId));

    return assessmentsAsync.when(
      data: (assessments) {
        if (assessments.isEmpty) {
          return const Center(child: Text('No grades recorded yet.'));
        }

        final Map<String, List<AssessmentWithCourse>> grouped = {};
        for (var a in assessments) {
          final courseName = a.course.name;
          if (!grouped.containsKey(courseName)) {
            grouped[courseName] = [];
          }
          grouped[courseName]!.add(a);
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: grouped.keys.length,
          itemBuilder: (context, index) {
            final courseName = grouped.keys.elementAt(index);
            final items = grouped[courseName]!;
            final color = Color(int.parse(items.first.course.colorHex));

            double totalWeightedScore = 0;
            double totalWeight = 0;

            for (var item in items) {
              final scoreReceived = item.assessment.obtainedMarks ?? 0;
              final pct = (scoreReceived / item.assessment.maxMarks);
              totalWeightedScore += pct * item.assessment.weightagePct;
              totalWeight += item.assessment.weightagePct;
            }

            double currentGradePct = totalWeight > 0 ? (totalWeightedScore / totalWeight) * 100 : 0;

            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: ExpansionTile(
                leading: CircleAvatar(backgroundColor: color, radius: 16),
                title: Text(courseName, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  'Current Grade: ${currentGradePct.toStringAsFixed(1)}%',
                  style: TextStyle(
                    color: currentGradePct >= 80 ? Colors.green : (currentGradePct >= 60 ? Colors.orange : Colors.red),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                children: items.map((item) {
                  final scoreReceived = item.assessment.obtainedMarks ?? 0;
                  final scorePct = (scoreReceived / item.assessment.maxMarks) * 100;
                  return ListTile(
                    title: Text(item.assessment.name),
                    subtitle: Text('Weight: ${item.assessment.weightagePct}%'),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${scoreReceived}/${item.assessment.maxMarks}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          '${scorePct.toStringAsFixed(1)}%',
                          style: const TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('Error: $e')),
    );
  }
}
