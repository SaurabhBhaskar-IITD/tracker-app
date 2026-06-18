import 'dart:io';
import 'package:icalendar_parser/icalendar_parser.dart';
import 'package:intl/intl.dart';

class ParsedClassEvent {
  final String courseName;
  final String location;
  final String instructor;
  final int dayOfWeek; // 1 = Monday, 7 = Sunday
  final String startTime; // "HH:mm"
  final String endTime; // "HH:mm"
  final String colorHex;

  ParsedClassEvent({
    required this.courseName,
    required this.location,
    required this.instructor,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.colorHex,
  });
}

class IcsParserService {
  static final List<String> _colors = [
    '0xFFEF5350', '0xFFAB47BC', '0xFF7E57C2', '0xFF5C6BC0', 
    '0xFF29B6F6', '0xFF26A69A', '0xFF66BB6A', '0xFFFFA726',
    '0xFFFF7043', '0xFF8D6E63'
  ];

  static Future<List<ParsedClassEvent>> parseFile(String filePath) async {
    final file = File(filePath);
    final contents = await file.readAsString();
    
    final iCalendar = ICalendar.fromString(contents);
    final List<ParsedClassEvent> events = [];
    int colorIndex = 0;

    final Map<String, String> courseColors = {};

    if (iCalendar.data.isNotEmpty) {
      for (var element in iCalendar.data) {
        if (element['type'] == 'VEVENT') {
          final summary = element['summary']?.toString() ?? 'Unknown Course';
          final location = element['location']?.toString() ?? '';
          final description = element['description']?.toString() ?? '';
          
          String instructor = '';
          if (description.toLowerCase().contains('instructor:')) {
             final parts = description.split(RegExp(r'\n|\\n'));
             for (var part in parts) {
               if (part.toLowerCase().contains('instructor:')) {
                 instructor = part.split(':')[1].trim();
               }
             }
          }

          var dtstart = element['dtstart'];
          var dtend = element['dtend'];

          if (dtstart != null && dtend != null) {
            DateTime start;
            DateTime end;
            
            try {
              if (dtstart is IcsDateTime) {
                start = dtstart.toDateTime() ?? DateTime.now();
              } else {
                start = DateTime.parse(dtstart.toString());
              }

              if (dtend is IcsDateTime) {
                end = dtend.toDateTime() ?? DateTime.now();
              } else {
                end = DateTime.parse(dtend.toString());
              }
            } catch (e) {
              // Skip unparseable dates
              continue;
            }

            if (!courseColors.containsKey(summary)) {
              courseColors[summary] = _colors[colorIndex % _colors.length];
              colorIndex++;
            }

            final dayOfWeek = start.weekday;
            final startTimeStr = DateFormat('HH:mm').format(start);
            final endTimeStr = DateFormat('HH:mm').format(end);

            events.add(ParsedClassEvent(
              courseName: summary,
              location: location,
              instructor: instructor,
              dayOfWeek: dayOfWeek,
              startTime: startTimeStr,
              endTime: endTimeStr,
              colorHex: courseColors[summary]!,
            ));
          }
        }
      }
    }
    
    // De-duplicate recurring events for the timetable representation
    final Map<String, ParsedClassEvent> uniqueEvents = {};
    for (var ev in events) {
      final key = '${ev.courseName}_${ev.dayOfWeek}_${ev.startTime}';
      if (!uniqueEvents.containsKey(key)) {
        uniqueEvents[key] = ev;
      }
    }

    return uniqueEvents.values.toList();
  }
}
