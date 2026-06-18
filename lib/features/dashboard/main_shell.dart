import 'package:flutter/material.dart';
import '../timetable/timetable_screen.dart';
import '../attendance/attendance_screen.dart';
import '../tasks/tasks_screen.dart';
import 'dashboard_screen.dart';

class MainShell extends StatefulWidget {
  final int semesterId;
  const MainShell({super.key, required this.semesterId});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      DashboardScreen(semesterId: widget.semesterId),
      const TimetableScreen(),
      AttendanceScreen(semesterId: widget.semesterId),
      TasksScreen(semesterId: widget.semesterId),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Timetable'),
          NavigationDestination(icon: Icon(Icons.rule_outlined), selectedIcon: Icon(Icons.rule), label: 'Attendance'),
          NavigationDestination(icon: Icon(Icons.task_alt_outlined), selectedIcon: Icon(Icons.task_alt), label: 'Tasks'),
        ],
      ),
    );
  }
}
