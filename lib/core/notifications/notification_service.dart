import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tz.initializeTimeZones();
    
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
        
    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );
    
    await _notificationsPlugin.initialize(settings: initializationSettings);
  }

  Future<void> scheduleClassReminder(int id, String courseName, String time, DateTime date) async {
    final androidPlatformChannelSpecifics = const AndroidNotificationDetails(
      'class_reminders',
      'Class Reminders',
      channelDescription: 'Notifications for upcoming classes',
      importance: Importance.high,
      priority: Priority.high,
    );
    
    final platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);

    final parts = time.split(':');
    var scheduledDate = DateTime(date.year, date.month, date.day, int.parse(parts[0]), int.parse(parts[1]));
    
    // Remind 15 mins before
    scheduledDate = scheduledDate.subtract(const Duration(minutes: 15));

    if (scheduledDate.isBefore(DateTime.now())) return;

    await _notificationsPlugin.zonedSchedule(
      id: id,
      title: 'Upcoming Class',
      body: '$courseName starts in 15 minutes at $time',
      scheduledDate: tz.TZDateTime.from(scheduledDate, tz.local),
      notificationDetails: platformChannelSpecifics,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  Future<void> scheduleAssignmentReminder(int id, String title, DateTime dueDate) async {
    final androidPlatformChannelSpecifics = const AndroidNotificationDetails(
      'assignment_reminders',
      'Assignment Reminders',
      channelDescription: 'Notifications for due assignments',
      importance: Importance.high,
      priority: Priority.high,
    );
    
    final platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);

    // Remind 1 day before
    var scheduledDate = dueDate.subtract(const Duration(days: 1));

    if (scheduledDate.isBefore(DateTime.now())) return;

    await _notificationsPlugin.zonedSchedule(
      id: id,
      title: 'Assignment Due Soon',
      body: '$title is due tomorrow!',
      scheduledDate: tz.TZDateTime.from(scheduledDate, tz.local),
      notificationDetails: platformChannelSpecifics,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }
}
