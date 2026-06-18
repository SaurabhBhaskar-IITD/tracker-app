import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as d;
import '../../../core/services/ics_parser_service.dart';
import '../../../core/database/database.dart';
import '../../../core/database/providers.dart';

class ImportTimetableScreen extends ConsumerStatefulWidget {
  final int semesterId;
  const ImportTimetableScreen({super.key, required this.semesterId});

  @override
  ConsumerState<ImportTimetableScreen> createState() => _ImportTimetableScreenState();
}

class _ImportTimetableScreenState extends ConsumerState<ImportTimetableScreen> {
  List<ParsedClassEvent> _parsedEvents = [];
  bool _isLoading = false;

  Future<void> _pickAndParseFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['ics'],
    );

    if (result != null && result.files.single.path != null) {
      setState(() { _isLoading = true; });
      try {
        final events = await IcsParserService.parseFile(result.files.single.path!);
        setState(() {
          _parsedEvents = events;
        });
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error parsing file: $e')),
          );
        }
      } finally {
        setState(() { _isLoading = false; });
      }
    }
  }

  Future<void> _saveTimetable() async {
    if (_parsedEvents.isEmpty) return;

    setState(() { _isLoading = true; });
    
    final db = ref.read(databaseProvider);
    
    await db.transaction(() async {
      final Set<String> courseNames = _parsedEvents.map((e) => e.courseName).toSet();
      final Map<String, int> courseIdMap = {};

      for (var name in courseNames) {
        final event = _parsedEvents.firstWhere((e) => e.courseName == name);
        final courseId = await db.into(db.courses).insert(CoursesCompanion(
          semesterId: d.Value(widget.semesterId),
          name: d.Value(name),
          code: d.Value(name.substring(0, name.length > 5 ? 5 : name.length).toUpperCase()),
          colorHex: d.Value(event.colorHex),
        ));
        courseIdMap[name] = courseId;
      }

      for (var event in _parsedEvents) {
        final courseId = courseIdMap[event.courseName]!;
        await db.into(db.classSchedules).insert(ClassSchedulesCompanion(
          courseId: d.Value(courseId),
          dayOfWeek: d.Value(event.dayOfWeek),
          startTime: d.Value(event.startTime),
          endTime: d.Value(event.endTime),
          room: d.Value(event.location),
          instructor: d.Value(event.instructor),
        ));
      }
    });

    setState(() { _isLoading = false; });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Timetable imported successfully!')),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Import ICS Schedule'),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: FilledButton.icon(
                onPressed: _pickAndParseFile,
                icon: const Icon(Icons.upload_file),
                label: const Text('Select .ics File'),
              ),
            ),
            if (_parsedEvents.isNotEmpty) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Preview Imported Classes',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: _parsedEvents.length,
                  itemBuilder: (context, index) {
                    final ev = _parsedEvents[index];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Color(int.parse(ev.colorHex)),
                      ),
                      title: Text(ev.courseName),
                      subtitle: Text('Day ${ev.dayOfWeek} | ${ev.startTime} - ${ev.endTime}'),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() {
                            _parsedEvents = [];
                          });
                        },
                        child: const Text('Clear'),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: FilledButton(
                        onPressed: _saveTimetable,
                        child: const Text('Save Timetable'),
                      ),
                    ),
                  ],
                ),
              )
            ] else if (!_isLoading) ...[
              const Expanded(
                child: Center(
                  child: Text('No classes imported yet.'),
                ),
              )
            ]
          ],
        ),
    );
  }
}
