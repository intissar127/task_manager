import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
// import 'package:flutter_timezone/flutter_timezone.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tz.initializeTimeZones();
    // final String timeZoneName = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation('Africa/Tunis'));

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await _notificationsPlugin.initialize(initializationSettings);

    // ✅ < était manquant ici
    final bool? granted = await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    print("🔔 Permission notifications accordée: $granted");

    // ✅ < était manquant ici aussi
    final bool? exactGranted = await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestExactAlarmsPermission();
    print("⏰ Permission alarmes exactes accordée: $exactGranted");
  }

  static Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    // ✅ SÉCURITÉ — réinitialise le fuseau horaire à chaque appel
    // Nécessaire car hot restart peut sauter main()
    try {
      tz.initializeTimeZones();
      // final String timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation('Africa/Tunis'));
    } catch (e) {
      // Déjà initialisé — pas de problème
      print("ℹ️ Timezone déjà initialisé: $e");
    }

    print("🔔 scheduleNotification appelé");
    print("   id: $id");
    print("   scheduledDate: $scheduledDate");
    print("   maintenant: ${DateTime.now()}");
    print("   dans le passé? ${scheduledDate.isBefore(DateTime.now())}");

    if (scheduledDate.isBefore(DateTime.now())) {
      print("❌ Date dans le passé — notification annulée");
      return;
    }

    print("✅ Planification en cours...");

    await _notificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(scheduledDate, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'task_reminders',
          'Rappels de tâches',
          channelDescription:
              'Notifications pour les rappels de tâches planifiées',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );

    print("✅ Notification planifiée avec succès — id: $id à $scheduledDate");
  }

  static Future<void> showTestNotification() async {
    await _notificationsPlugin.show(
      0,
      'Test notification',
      'Si tu vois ceci, le système fonctionne ✅',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'task_reminders',
          'Rappels de tâches',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
    );
  }

  static Future<void> cancelNotification(int id) async {
    await _notificationsPlugin.cancel(id);
  }
}
