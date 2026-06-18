import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as d;
import 'core/constants/theme.dart';
import 'core/notifications/notification_service.dart';
import 'core/database/providers.dart';

import 'features/semester/create_semester_screen.dart';
import 'features/dashboard/main_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService().init();
  runApp(const ProviderScope(child: SemesterTrackerApp()));
}

class SemesterTrackerApp extends StatelessWidget {
  const SemesterTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Semester Tracker',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: const InitialRouteScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class InitialRouteScreen extends ConsumerWidget {
  const InitialRouteScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(databaseProvider);
    return StreamBuilder(
      stream: (db.select(db.semesters)..limit(1)..orderBy([(t) => d.OrderingTerm.desc(t.id)])).watchSingleOrNull(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final currentSemester = snapshot.data;
        if (currentSemester == null) {
          return const CreateSemesterScreen();
        } else {
          return MainShell(semesterId: currentSemester.id);
        }
      },
    );
  }
}

class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Semester Tracker'),
      ),
      body: const Center(
        child: Text(
          'Semester Setup & Dashboard Coming Soon!',
          style: TextStyle(fontSize: 18),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        child: const Icon(Icons.add),
      ),
    );
  }
}
