import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// NotificationService
/// - Keeps your existing scheduled reminders (medication/vaccine/vet/grooming)
/// - Adds instant local notifications for Care Task updates (owner/sitter)
///
/// IMPORTANT:
/// This is LOCAL notification only. For "instant even when app is killed",
/// you would need FCM push notifications.
class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;

    tzdata.initializeTimeZones();
    // Your project doesn't include a timezone detector plugin, so keep UTC.
    tz.setLocalLocation(tz.getLocation('UTC'));

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    await _plugin.initialize(initSettings);

    // Android 13+ notification permission
    final androidImpl =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();

    _initialized = true;
  }

  static int _makeIdBase(String a, String b) {
    final seed = ("$a|$b").hashCode;
    final r = Random(seed);
    return 100000 + r.nextInt(800000);
  }

  // ---------------------------------------------------------------------------
  // Scheduled reminders (existing)
  // ---------------------------------------------------------------------------

  static Future<void> scheduleMedicationNotifications({
    required String catName,
    required String drugName,
    required DateTimeRange range,
    required List<TimeOfDay> times,
  }) async {
    if (!_initialized) await init();
    if (times.isEmpty) return;

    final start = DateTime(range.start.year, range.start.month, range.start.day);
    final end = DateTime(range.end.year, range.end.month, range.end.day);

    final days = end.difference(start).inDays + 1;
    final total = days * times.length;
    if (total > 2000) {
      throw Exception("Too many notifications ($total). Reduce date range or times.");
    }

    const androidDetails = AndroidNotificationDetails(
      'medication_channel',
      'Medication Reminders',
      channelDescription: 'Reminders to give medication',
      importance: Importance.max,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);

    final idBase = _makeIdBase(catName, drugName);
    int idCounter = 0;

    for (int d = 0; d < days; d++) {
      final day = start.add(Duration(days: d));
      for (final t in times) {
        final scheduled = DateTime(day.year, day.month, day.day, t.hour, t.minute);
        if (scheduled.isBefore(DateTime.now())) continue;

        final tzTime = tz.TZDateTime.from(scheduled.toUtc(), tz.local);
        final notifId = idBase + idCounter;

        try {
          await _plugin.zonedSchedule(
            notifId,
            "Medication Reminder",
            "$catName: Give $drugName",
            tzTime,
            details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        } on PlatformException catch (e) {
          if (e.code == 'exact_alarms_not_permitted') {
            await _plugin.zonedSchedule(
              notifId,
              "Medication Reminder",
              "$catName: Give $drugName",
              tzTime,
              details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
            );
          } else {
            rethrow;
          }
        }

        idCounter++;
      }
    }
  }

  static Future<void> scheduleVaccineNotifications({
    required String catName,
    required String vaccineName,
    required DateTime date,
    required List<TimeOfDay> times,
  }) async {
    if (!_initialized) await init();
    if (times.isEmpty) return;

    final day = DateTime(date.year, date.month, date.day);

    const androidDetails = AndroidNotificationDetails(
      'vaccine_channel',
      'Vaccination Reminders',
      channelDescription: 'Reminders for upcoming vaccinations',
      importance: Importance.max,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);

    final idBase = _makeIdBase(catName, "vax:$vaccineName");
    int idCounter = 0;

    for (final t in times) {
      final scheduled = DateTime(day.year, day.month, day.day, t.hour, t.minute);
      if (scheduled.isBefore(DateTime.now())) continue;

      final tzTime = tz.TZDateTime.from(scheduled.toUtc(), tz.local);
      final notifId = idBase + idCounter;

      try {
        await _plugin.zonedSchedule(
          notifId,
          "Vaccination Reminder",
          "$catName: $vaccineName vaccination",
          tzTime,
          details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      } on PlatformException catch (e) {
        if (e.code == 'exact_alarms_not_permitted') {
          await _plugin.zonedSchedule(
            notifId,
            "Vaccination Reminder",
            "$catName: $vaccineName vaccination",
            tzTime,
            details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        } else {
          rethrow;
        }
      }

      idCounter++;
    }
  }

  static Future<void> scheduleGroomingNotifications({
    required String catName,
    required String groomingType,
    required DateTimeRange range,
    required List<TimeOfDay> times,
  }) async {
    if (!_initialized) await init();
    if (times.isEmpty) return;

    final start = DateTime(range.start.year, range.start.month, range.start.day);
    final end = DateTime(range.end.year, range.end.month, range.end.day);

    final days = end.difference(start).inDays + 1;
    final total = days * times.length;
    if (total > 2000) {
      throw Exception("Too many notifications ($total). Reduce date range or times.");
    }

    const androidDetails = AndroidNotificationDetails(
      'grooming_channel',
      'Grooming Reminders',
      channelDescription: 'Reminders for grooming activities',
      importance: Importance.max,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);

    final idBase = _makeIdBase(catName, "groom:$groomingType");
    int idCounter = 0;

    for (int d = 0; d < days; d++) {
      final day = start.add(Duration(days: d));
      for (final t in times) {
        final scheduled = DateTime(day.year, day.month, day.day, t.hour, t.minute);
        if (scheduled.isBefore(DateTime.now())) continue;

        final tzTime = tz.TZDateTime.from(scheduled.toUtc(), tz.local);
        final notifId = idBase + idCounter;
        idCounter++;

        try {
          await _plugin.zonedSchedule(
            notifId,
            "Grooming Reminder",
            "$catName: $groomingType",
            tzTime,
            details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        } on PlatformException catch (e) {
          if (e.code == 'exact_alarms_not_permitted') {
            await _plugin.zonedSchedule(
              notifId,
              "Grooming Reminder",
              "$catName: $groomingType",
              tzTime,
              details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
            );
          } else {
            rethrow;
          }
        }
      }
    }
  }

  static Future<void> scheduleVeterinaryNotifications({
    required String catName,
    required String type,
    required DateTimeRange range,
    required List<TimeOfDay> times,
  }) async {
    if (!_initialized) await init();
    if (times.isEmpty) return;

    final start = DateTime(range.start.year, range.start.month, range.start.day);
    final end = DateTime(range.end.year, range.end.month, range.end.day);

    final days = end.difference(start).inDays + 1;
    final total = days * times.length;
    if (total > 2000) {
      throw Exception("Too many notifications ($total). Reduce date range or times.");
    }

    const androidDetails = AndroidNotificationDetails(
      'veterinary_channel',
      'Veterinary Reminders',
      channelDescription: 'Reminders for veterinary visits',
      importance: Importance.max,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);

    final idBase = _makeIdBase(catName, "vet:$type");
    int idCounter = 0;

    for (int d = 0; d < days; d++) {
      final day = start.add(Duration(days: d));
      for (final t in times) {
        final scheduled = DateTime(day.year, day.month, day.day, t.hour, t.minute);
        if (scheduled.isBefore(DateTime.now())) continue;

        final tzTime = tz.TZDateTime.from(scheduled.toUtc(), tz.local);
        final notifId = idBase + idCounter;

        try {
          await _plugin.zonedSchedule(
            notifId,
            "Veterinary Reminder",
            "$catName: $type",
            tzTime,
            details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        } on PlatformException catch (e) {
          if (e.code == 'exact_alarms_not_permitted') {
            await _plugin.zonedSchedule(
              notifId,
              "Veterinary Reminder",
              "$catName: $type",
              tzTime,
              details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
            );
          } else {
            rethrow;
          }
        }

        idCounter++;
      }
    }
  }

  static Future<void> scheduleVaccinationNotifications({
    required String catName,
    required String vaccineName,
    required DateTimeRange range,
    required List<TimeOfDay> times,
  }) async {
    if (!_initialized) await init();
    if (times.isEmpty) return;

    final start = DateTime(range.start.year, range.start.month, range.start.day);
    final end = DateTime(range.end.year, range.end.month, range.end.day);

    final days = end.difference(start).inDays + 1;
    final total = days * times.length;
    if (total > 2000) {
      throw Exception("Too many notifications ($total). Reduce date range or times.");
    }

    const androidDetails = AndroidNotificationDetails(
      'vaccine_channel',
      'Vaccination Reminders',
      channelDescription: 'Reminders for upcoming vaccinations',
      importance: Importance.max,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);

    final idBase = _makeIdBase(catName, "vaxrange:$vaccineName");
    int idCounter = 0;

    for (int d = 0; d < days; d++) {
      final day = start.add(Duration(days: d));
      for (final t in times) {
        final scheduled = DateTime(day.year, day.month, day.day, t.hour, t.minute);
        if (scheduled.isBefore(DateTime.now())) continue;

        final tzTime = tz.TZDateTime.from(scheduled.toUtc(), tz.local);
        final notifId = idBase + idCounter;

        try {
          await _plugin.zonedSchedule(
            notifId,
            "Vaccination Reminder",
            "$catName: $vaccineName vaccination",
            tzTime,
            details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        } on PlatformException catch (e) {
          if (e.code == 'exact_alarms_not_permitted') {
            await _plugin.zonedSchedule(
              notifId,
              "Vaccination Reminder",
              "$catName: $vaccineName vaccination",
              tzTime,
              details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
            );
          } else {
            rethrow;
          }
        }

        idCounter++;
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Instant notifications (Care Task updates)
  // ---------------------------------------------------------------------------

  static Future<void> _showInstant({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!_initialized) await init();

    const androidDetails = AndroidNotificationDetails(
      'care_task_updates',
      'Care Task Updates',
      channelDescription: 'Updates about assigned care tasks',
      importance: Importance.max,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);

    await _plugin.show(id, title, body, details);
  }

  static int _taskNotifId(int taskId, String type) {
    return _makeIdBase('task:$taskId', type);
  }

  /// Owner: sitter completed task -> needs approval
  static Future<void> showOwnerTaskNeedsApproval({
    required int taskId,
    required String catName,
    required String date,
    String? time,
  }) async {
    final when = [date, if ((time ?? '').trim().isNotEmpty) time].join(' ');
    await _showInstant(
      id: _taskNotifId(taskId, 'owner_needs_approval'),
      title: 'Task Completed',
      body: '$catName task completed ($when). Tap to approve / reject.',
    );
  }

  /// Owner: summary on app open / poll
  static Future<void> showOwnerTasksAwaitingApprovalSummary({
    required int count,
  }) async {
    if (count <= 0) return;
    await _showInstant(
      id: _makeIdBase('owner', 'awaiting_approval_summary'),
      title: 'Tasks Awaiting Approval',
      body: 'You have $count completed task(s) waiting for approval.',
    );
  }

  /// Sitter: new task assigned
  static Future<void> showSitterNewTaskAssigned({
    int? taskId,
    required String catName,
    String? whenText,
  }) async {
    final id = (taskId != null && taskId > 0)
        ? _taskNotifId(taskId, 'sitter_new_task')
        : _makeIdBase('sitter_new_task', catName);

    await _showInstant(
      id: id,
      title: 'New Care Task',
      body: whenText == null || whenText.trim().isEmpty
          ? '$catName: New task assigned.'
          : '$catName: New task assigned ($whenText).',
    );
  }

  /// Sitter: owner approved
  static Future<void> showSitterTaskApproved({
    int? taskId,
    required String catName,
  }) async {
    final id = (taskId != null && taskId > 0)
        ? _taskNotifId(taskId, 'sitter_approved')
        : _makeIdBase('sitter_approved', catName);

    await _showInstant(
      id: id,
      title: 'Task Approved',
      body: 'Owner approved your completed task for $catName.',
    );
  }

  /// Sitter: owner rejected / needs changes
  static Future<void> showSitterTaskNeedsChanges({
    int? taskId,
    required String catName,
  }) async {
    final id = (taskId != null && taskId > 0)
        ? _taskNotifId(taskId, 'sitter_needs_changes')
        : _makeIdBase('sitter_needs_changes', catName);

    await _showInstant(
      id: id,
      title: 'Task Needs Changes',
      body: 'Owner requested changes for $catName. Please update the task and complete again.',
    );
  }

  // ---------------------------------------------------------------------------
  // Backward-compatible wrappers (your patched dashboards call these names)
  // ---------------------------------------------------------------------------

  /// Wrapper used by some patched sitter dashboards
  static Future<void> showTaskApproved({
    required String catName,
    int? taskId,
  }) async {
    await showSitterTaskApproved(taskId: taskId, catName: catName);
  }

  /// Wrapper used by some patched sitter dashboards
  static Future<void> showTaskNeedsChanges({
    required String catName,
    int? taskId,
  }) async {
    await showSitterTaskNeedsChanges(taskId: taskId, catName: catName);
  }

  /// Wrapper used by some earlier "task assigned" patch
  static Future<void> showCareTaskAssignedNotification({
    required String catName,
    String? whenText,
    int? taskId,
  }) async {
    await showSitterNewTaskAssigned(taskId: taskId, catName: catName, whenText: whenText);
  }

  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}
