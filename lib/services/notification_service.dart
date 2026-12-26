import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/task.dart';

/// Contrat de programmation des notifications locales pour les tâches.
///
/// Cette abstraction permet d'injecter une implémentation factice lors des
/// tests unitaires sans dépendre du canal natif Android / iOS.
abstract class TaskNotificationScheduler {
  Future<void> initialize();
  Future<void> scheduleTaskReminders(Task task);
  Future<void> cancelTaskReminders(int taskId);
  Future<void> syncAllReminders(List<Task> tasks);
}

/// Implémentation factice (aucune notification système), utile en tests et web.
class NoOpNotificationScheduler implements TaskNotificationScheduler {
  const NoOpNotificationScheduler();

  @override
  Future<void> initialize() async {}

  @override
  Future<void> scheduleTaskReminders(Task task) async {}

  @override
  Future<void> cancelTaskReminders(int taskId) async {}

  @override
  Future<void> syncAllReminders(List<Task> tasks) async {}
}

/// Service singleton gérant la programmation et l'annulation des notifications
/// locales lorsqu'un rappel est activé sur une tâche (**15 min avant**
/// l'échéance/rappel et **à l'heure exacte**).
class NotificationService implements TaskNotificationScheduler {
  NotificationService._internal();

  static final NotificationService instance = NotificationService._internal();

  static const String _channelId = 'taskflow_reminders';
  static const String _channelName = 'Rappels de tâches';
  static const String _channelDescription =
      'Notifications envoyées 15 minutes avant et à l’heure d’exécution des tâches.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _canUseExactAlarms = false;

  /// Identifiant déterministe pour le rappel anticipé (15 minutes avant).
  static int preReminderId(int taskId) => taskId * 2;

  /// Identifiant déterministe pour le rappel à l'heure exacte.
  static int exactTimeId(int taskId) => taskId * 2 + 1;

  bool get _isSupportedPlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  @override
  Future<void> initialize() async {
    if (_initialized || !_isSupportedPlatform) return;

    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.UTC);

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings darwinSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    try {
      await _plugin.initialize(settings: settings);

      if (defaultTargetPlatform == TargetPlatform.android) {
        final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
            _plugin.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();

        await androidPlugin?.requestNotificationsPermission();
        _canUseExactAlarms =
            await androidPlugin?.requestExactAlarmsPermission() ?? false;
      }

      _initialized = true;
    } catch (error) {
      debugPrint('Initialisation notifications ignorée : $error');
    }
  }

  NotificationDetails _buildDetails({required bool urgent}) {
    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: urgent ? Importance.high : Importance.defaultImportance,
      priority: urgent ? Priority.high : Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
    );

    const DarwinNotificationDetails darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    return NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );
  }

  AndroidScheduleMode get _scheduleMode => _canUseExactAlarms
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;

  @override
  Future<void> scheduleTaskReminders(Task task) async {
    final int? taskId = task.id;
    if (taskId == null) return;

    // On commence toujours par nettoyer les anciens rappels liés à cette tâche.
    await cancelTaskReminders(taskId);

    final DateTime? targetTime = task.effectiveReminderTime;
    if (!_initialized ||
        task.isCompleted ||
        !task.reminderEnabled ||
        targetTime == null) {
      return;
    }

    final DateTime now = DateTime.now();
    final DateTime preReminder = targetTime.subtract(
      const Duration(minutes: 15),
    );

    // 1. Rappel anticipé 15 minutes avant (si encore dans le futur).
    if (preReminder.isAfter(now)) {
      await _scheduleSingle(
        id: preReminderId(taskId),
        scheduledDate: preReminder,
        title: 'Dans 15 min : ${task.title}',
        body: 'Votre tâche approche de son heure d’exécution.',
        urgent: false,
        payload: 'task:$taskId',
      );
    }

    // 2. Rappel à l'heure exacte d'exécution (si encore dans le futur).
    if (targetTime.isAfter(now)) {
      await _scheduleSingle(
        id: exactTimeId(taskId),
        scheduledDate: targetTime,
        title: 'Rappel : ${task.title}',
        body: task.description.trim().isNotEmpty
            ? task.description.trim()
            : 'Il est temps de réaliser cette tâche.',
        urgent: true,
        payload: 'task:$taskId',
      );
    }
  }

  Future<void> _scheduleSingle({
    required int id,
    required DateTime scheduledDate,
    required String title,
    required String body,
    required bool urgent,
    required String payload,
  }) async {
    // Convertit l'heure locale vers le même instant absolu en UTC pour éviter
    // toute erreur de résolution de fuseau horaire système.
    final tz.TZDateTime tzDate =
        tz.TZDateTime.from(scheduledDate.toUtc(), tz.UTC);

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzDate,
        notificationDetails: _buildDetails(urgent: urgent),
        androidScheduleMode: _scheduleMode,
        payload: payload,
      );
    } catch (error) {
      debugPrint('Programmation notification #$id échouée : $error');
    }
  }

  @override
  Future<void> cancelTaskReminders(int taskId) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: preReminderId(taskId));
      await _plugin.cancel(id: exactTimeId(taskId));
    } catch (error) {
      debugPrint('Annulation notifications tâche #$taskId échouée : $error');
    }
  }

  @override
  Future<void> syncAllReminders(List<Task> tasks) async {
    if (!_initialized) return;
    for (final Task task in tasks) {
      if (task.id == null) continue;
      if (task.isCompleted || !task.reminderEnabled || task.effectiveReminderTime == null) {
        await cancelTaskReminders(task.id!);
      } else {
        await scheduleTaskReminders(task);
      }
    }
  }
}
