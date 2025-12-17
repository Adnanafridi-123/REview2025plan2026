import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz_data;

/// Callback function type for handling notification actions
typedef NotificationActionCallback = void Function(String actionId, String? payload);

/// Professional notification service for Plan 2026
/// Features: Action buttons, rich styling, proper sound, countdown timers
class NotificationHelper {
  static final NotificationHelper _instance = NotificationHelper._internal();
  factory NotificationHelper() => _instance;
  NotificationHelper._internal();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  
  // Callback for notification actions
  static NotificationActionCallback? onActionCallback;

  // Channel IDs with high priority
  static const String goalChannelId = 'plan2026_goals_v2';
  static const String habitChannelId = 'plan2026_habits_v2';
  static const String reminderChannelId = 'plan2026_reminders_v2';

  // Action IDs
  static const String actionYes = 'ACTION_YES';
  static const String actionNo = 'ACTION_NO';
  static const String actionSnooze = 'ACTION_SNOOZE';

  /// Initialize the notification service - call this in main.dart
  Future<void> init() async {
    if (_initialized) return;

    // Initialize timezone
    tz_data.initializeTimeZones();
    
    // Get device timezone and set it
    final String timeZoneName = _getDeviceTimeZone();
    tz.setLocalLocation(tz.getLocation(timeZoneName));
    debugPrint('🕐 Notification timezone: $timeZoneName');

    // Android settings with action buttons
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    
    // iOS settings with action categories
    final iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
      notificationCategories: [
        DarwinNotificationCategory(
          'goal_category',
          actions: [
            DarwinNotificationAction.plain('yes', 'Done ✓'),
            DarwinNotificationAction.plain('no', 'Skip'),
          ],
        ),
        DarwinNotificationCategory(
          'habit_category',
          actions: [
            DarwinNotificationAction.plain('yes', 'Completed ✓'),
            DarwinNotificationAction.plain('no', 'Not Today'),
          ],
        ),
      ],
    );

    // Initialize plugin with action handler
    await _plugin.initialize(
      InitializationSettings(android: androidSettings, iOS: iosSettings),
      onDidReceiveNotificationResponse: _onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: _onBackgroundNotificationResponse,
    );

    // Create notification channels for Android
    await _createChannels();
    
    // Request permissions
    await requestPermissions();

    _initialized = true;
    debugPrint('✅ NotificationHelper initialized with action buttons');
  }

  /// Get device timezone name
  String _getDeviceTimeZone() {
    try {
      final now = DateTime.now();
      final offset = now.timeZoneOffset;
      final hours = offset.inHours;
      final minutes = offset.inMinutes.remainder(60).abs();
      
      // Map common offsets to timezone names
      if (hours == 5 && minutes == 0) return 'Asia/Karachi';
      if (hours == 5 && minutes == 30) return 'Asia/Kolkata';
      if (hours == 4 && minutes == 0) return 'Asia/Dubai';
      if (hours == 3 && minutes == 0) return 'Asia/Riyadh';
      if (hours == 0 && minutes == 0) return 'UTC';
      if (hours == 1 && minutes == 0) return 'Europe/Paris';
      if (hours == -5 && minutes == 0) return 'America/New_York';
      if (hours == -8 && minutes == 0) return 'America/Los_Angeles';
      if (hours == 8 && minutes == 0) return 'Asia/Singapore';
      if (hours == 9 && minutes == 0) return 'Asia/Tokyo';
      
      return 'Asia/Karachi'; // Default
    } catch (e) {
      return 'UTC';
    }
  }

  /// Create notification channels for Android with enhanced settings
  Future<void> _createChannels() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    
    if (android == null) return;

    // Goal notifications channel - High priority with custom vibration
    await android.createNotificationChannel(
      AndroidNotificationChannel(
        goalChannelId,
        '🎯 Goal Reminders',
        description: 'Important reminders for your Plan 2026 goals',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 500, 200, 500, 200, 500]),
        enableLights: true,
        ledColor: const Color(0xFF6366F1),
        showBadge: true,
      ),
    );

    // Habit notifications channel - High priority
    await android.createNotificationChannel(
      AndroidNotificationChannel(
        habitChannelId,
        '✨ Habit Reminders',
        description: 'Daily habit completion reminders',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 400, 200, 400]),
        enableLights: true,
        ledColor: const Color(0xFF10B981),
        showBadge: true,
      ),
    );

    // General reminders channel
    await android.createNotificationChannel(
      AndroidNotificationChannel(
        reminderChannelId,
        '🔔 General Reminders',
        description: 'General Plan 2026 reminders and alerts',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 300, 200, 300]),
        enableLights: true,
        ledColor: const Color(0xFFF59E0B),
        showBadge: true,
      ),
    );

    debugPrint('✅ Enhanced notification channels created');
  }

  /// Request notification permissions
  Future<bool> requestPermissions() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    
    if (android != null) {
      // Request notification permission (Android 13+)
      final granted = await android.requestNotificationsPermission();
      // Request exact alarm permission (Android 12+)
      await android.requestExactAlarmsPermission();
      debugPrint('🔔 Notification permission: ${granted == true ? "granted" : "denied"}');
      return granted ?? false;
    }
    return true;
  }

  /// Handle notification response (tap or action button)
  void _onNotificationResponse(NotificationResponse response) {
    debugPrint('🔔 Notification response: ${response.actionId} - ${response.payload}');
    
    if (response.actionId != null && onActionCallback != null) {
      onActionCallback!(response.actionId!, response.payload);
    }
  }

  /// Background notification response handler (must be top-level or static)
  @pragma('vm:entry-point')
  static void _onBackgroundNotificationResponse(NotificationResponse response) {
    debugPrint('🔔 Background notification response: ${response.actionId} - ${response.payload}');
    
    if (response.actionId != null && onActionCallback != null) {
      onActionCallback!(response.actionId!, response.payload);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SHOW NOTIFICATIONS IMMEDIATELY
  // ═══════════════════════════════════════════════════════════════════════════

  /// Test scheduled notification - shows after 10 seconds
  Future<void> testScheduledNotification() async {
    final now = tz.TZDateTime.now(tz.local);
    final scheduledTime = now.add(const Duration(seconds: 10));
    
    debugPrint('🕐 Current time: $now');
    debugPrint('🕐 Scheduled for: $scheduledTime');
    debugPrint('🕐 Timezone: ${tz.local.name}');
    
    await _plugin.zonedSchedule(
      99999,
      '⏰ Scheduled Test - 10 Seconds!',
      'This notification was scheduled 10 seconds ago. Scheduling works! ✅',
      scheduledTime,
      NotificationDetails(
        android: AndroidNotificationDetails(
          reminderChannelId,
          '🔔 General Reminders',
          channelDescription: 'Test scheduled notification',
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 1000, 500, 1000]),
          icon: '@mipmap/ic_launcher',
          largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
          color: const Color(0xFFFF5722),
          colorized: true,
          fullScreenIntent: true,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );
    
    debugPrint('✅ Test notification scheduled for 10 seconds from now');
  }

  /// Show a beautiful test notification with action buttons
  Future<void> showTestNotification() async {
    await _plugin.show(
      0,
      '🎉 Plan 2026 - Notifications Active!',
      'Your reminders are ready! Tap YES to confirm or NO to dismiss.',
      NotificationDetails(
        android: AndroidNotificationDetails(
          reminderChannelId,
          'General Reminders',
          channelDescription: 'Test notification',
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 500, 200, 500]),
          icon: '@mipmap/ic_launcher',
          largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
          color: const Color(0xFF6366F1),
          colorized: true,
          styleInformation: const BigTextStyleInformation(
            '✅ Notifications are working perfectly!\n\n'
            '🔔 You will receive reminders for:\n'
            '   • Goals with countdown timers\n'
            '   • Daily habits tracking\n'
            '   • Health & fitness reminders\n\n'
            '💪 Stay focused and achieve your goals!',
            contentTitle: '🎉 Plan 2026 - Ready!',
            summaryText: 'Tap to open app',
          ),
          actions: [
            const AndroidNotificationAction(
              actionYes,
              '✓ Got it!',
              showsUserInterface: true,
              cancelNotification: true,
            ),
          ],
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          categoryIdentifier: 'goal_category',
        ),
      ),
    );
    debugPrint('✅ Beautiful test notification shown');
  }

  /// Show an immediate notification with rich styling
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
    String channelId = reminderChannelId,
    String? payload,
  }) async {
    await _plugin.show(
      id,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          'Plan 2026 Notifications',
          channelDescription: 'Plan 2026 app notifications',
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 400, 200, 400]),
          icon: '@mipmap/ic_launcher',
          largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
          color: const Color(0xFF10B981),
          colorized: true,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: payload,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SCHEDULE NOTIFICATIONS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Schedule a goal reminder notification with action buttons
  Future<void> scheduleGoalNotification({
    required String goalId,
    required String goalName,
    required String category,
    required int hour,
    required int minute,
    DateTime? deadline,
  }) async {
    final int notificationId = goalId.hashCode.abs() % 100000;
    
    // Calculate next occurrence of this time
    final scheduledTime = _nextInstanceOfTime(hour, minute);
    
    final emoji = _getCategoryEmoji(category);
    
    // Calculate time remaining
    String timeRemaining = '';
    if (deadline != null) {
      timeRemaining = getTimeRemaining(deadline);
    }
    
    final deadlineText = deadline != null 
        ? '⏰ $timeRemaining remaining\n📅 Deadline: ${_formatDate(deadline)}'
        : '';

    await _plugin.zonedSchedule(
      notificationId,
      '$emoji Goal: $goalName',
      'Did you work on this goal today?',
      scheduledTime,
      NotificationDetails(
        android: AndroidNotificationDetails(
          goalChannelId,
          '🎯 Goal Reminders',
          channelDescription: 'Daily goal reminders with action buttons',
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 500, 200, 500, 200, 500]),
          icon: '@mipmap/ic_launcher',
          largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
          color: const Color(0xFF6366F1),
          colorized: true,
          styleInformation: BigTextStyleInformation(
            '$deadlineText\n\n💪 Keep pushing toward your goal!\nTap YES if you made progress today.',
            contentTitle: '$emoji $goalName',
            summaryText: 'Goal Reminder',
          ),
          actions: [
            const AndroidNotificationAction(
              actionYes,
              '✓ YES - Done!',
              showsUserInterface: true,
              cancelNotification: true,
            ),
            const AndroidNotificationAction(
              actionNo,
              '✗ NO - Skip',
              showsUserInterface: false,
              cancelNotification: true,
            ),
            const AndroidNotificationAction(
              actionSnooze,
              '⏰ Later',
              showsUserInterface: false,
              cancelNotification: true,
            ),
          ],
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          categoryIdentifier: 'goal_category',
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'goal_$goalId',
    );

    debugPrint('✅ Goal notification scheduled: $goalName at $hour:$minute (ID: $notificationId)');
  }

  /// Schedule a habit reminder notification with action buttons
  Future<void> scheduleHabitNotification({
    required String habitId,
    required String habitName,
    required String category,
    required int hour,
    required int minute,
    int streak = 0,
  }) async {
    final int notificationId = habitId.hashCode.abs() % 100000;
    
    // Calculate next occurrence of this time
    final scheduledTime = _nextInstanceOfTime(hour, minute);
    
    final emoji = _getHabitEmoji(category);
    final streakText = streak > 0 
        ? '🔥 Amazing! $streak day streak!' 
        : '🌟 Start your streak today!';
    
    final motivationText = streak > 7 
        ? "You're on fire! Don't break the chain!" 
        : streak > 0 
            ? "Keep it going! You're building momentum!" 
            : "Every journey starts with a single step!";

    await _plugin.zonedSchedule(
      notificationId,
      '$emoji Habit: $habitName',
      'Did you complete this habit?',
      scheduledTime,
      NotificationDetails(
        android: AndroidNotificationDetails(
          habitChannelId,
          '✨ Habit Reminders',
          channelDescription: 'Daily habit reminders with action buttons',
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 400, 200, 400]),
          icon: '@mipmap/ic_launcher',
          largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
          color: const Color(0xFF10B981),
          colorized: true,
          styleInformation: BigTextStyleInformation(
            '$streakText\n\n$motivationText\n\nTap YES to mark as completed!',
            contentTitle: '$emoji $habitName',
            summaryText: 'Habit Reminder',
          ),
          actions: [
            const AndroidNotificationAction(
              actionYes,
              '✓ YES - Completed!',
              showsUserInterface: true,
              cancelNotification: true,
            ),
            const AndroidNotificationAction(
              actionNo,
              '✗ NO - Not Today',
              showsUserInterface: false,
              cancelNotification: true,
            ),
          ],
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          categoryIdentifier: 'habit_category',
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'habit_$habitId',
    );

    debugPrint('✅ Habit notification scheduled: $habitName at $hour:$minute (ID: $notificationId)');
  }

  /// Schedule a one-time notification at a specific date/time
  Future<void> scheduleOnce({
    required int id,
    required String title,
    required String body,
    required DateTime dateTime,
    String channelId = reminderChannelId,
  }) async {
    if (dateTime.isBefore(DateTime.now())) {
      debugPrint('⚠️ Cannot schedule notification in the past');
      return;
    }

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(dateTime, tz.local),
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          'Plan 2026 Notifications',
          channelDescription: 'Scheduled notifications',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'scheduled_$id',
    );

    debugPrint('✅ One-time notification scheduled: $title at $dateTime');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // CANCEL NOTIFICATIONS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Cancel a specific notification by ID
  Future<void> cancel(int id) async {
    await _plugin.cancel(id);
    debugPrint('❌ Notification cancelled: $id');
  }

  /// Cancel notification by string ID (hashed)
  Future<void> cancelByStringId(String stringId) async {
    final id = stringId.hashCode.abs() % 100000;
    await _plugin.cancel(id);
    debugPrint('❌ Notification cancelled: $stringId (ID: $id)');
  }

  /// Cancel all notifications
  Future<void> cancelAll() async {
    await _plugin.cancelAll();
    debugPrint('❌ All notifications cancelled');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // UTILITY METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Get the next instance of a specific time (today or tomorrow)
  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    
    return scheduled;
  }

  /// Get emoji for goal category
  String _getCategoryEmoji(String category) {
    switch (category.toLowerCase()) {
      case 'career': return '💼';
      case 'health': return '💪';
      case 'finance': return '💰';
      case 'personal': return '🎯';
      case 'education': return '📚';
      default: return '🎯';
    }
  }

  /// Get emoji for habit category
  String _getHabitEmoji(String category) {
    switch (category.toLowerCase()) {
      case 'health': return '❤️';
      case 'work': return '💼';
      case 'study': return '📚';
      case 'personal': return '🎯';
      case 'fitness': return '💪';
      default: return '✨';
    }
  }

  /// Format date for display
  String _formatDate(DateTime date) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  /// Get count of pending notifications
  Future<int> getPendingCount() async {
    final pending = await _plugin.pendingNotificationRequests();
    return pending.length;
  }

  /// Get list of pending notifications (for debugging)
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _plugin.pendingNotificationRequests();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // COUNTDOWN TIMER UTILITIES
  // ═══════════════════════════════════════════════════════════════════════════

  /// Get human-readable time remaining until deadline
  static String getTimeRemaining(DateTime deadline) {
    final now = DateTime.now();
    final difference = deadline.difference(now);
    
    if (difference.isNegative) {
      return 'Overdue!';
    }
    
    final days = difference.inDays;
    final hours = difference.inHours % 24;
    final minutes = difference.inMinutes % 60;
    
    if (days > 365) {
      final years = (days / 365).floor();
      final remainingMonths = ((days % 365) / 30).floor();
      return '$years year${years > 1 ? 's' : ''} ${remainingMonths > 0 ? '$remainingMonths month${remainingMonths > 1 ? 's' : ''}' : ''}';
    } else if (days > 30) {
      final months = (days / 30).floor();
      final remainingDays = days % 30;
      return '$months month${months > 1 ? 's' : ''} ${remainingDays > 0 ? '$remainingDays day${remainingDays > 1 ? 's' : ''}' : ''}';
    } else if (days > 0) {
      return '$days day${days > 1 ? 's' : ''} ${hours > 0 ? '$hours hr${hours > 1 ? 's' : ''}' : ''}';
    } else if (hours > 0) {
      return '$hours hour${hours > 1 ? 's' : ''} ${minutes > 0 ? '$minutes min' : ''}';
    } else if (minutes > 0) {
      return '$minutes minute${minutes > 1 ? 's' : ''}';
    } else {
      return 'Less than a minute';
    }
  }

  /// Get countdown percentage (0.0 to 1.0) for progress indicators
  static double getCountdownProgress(DateTime startDate, DateTime deadline) {
    final now = DateTime.now();
    final totalDuration = deadline.difference(startDate);
    final elapsed = now.difference(startDate);
    
    if (totalDuration.inSeconds <= 0) return 1.0;
    
    final progress = elapsed.inSeconds / totalDuration.inSeconds;
    return progress.clamp(0.0, 1.0);
  }

  /// Get urgency level for color coding (0: normal, 1: warning, 2: urgent, 3: overdue)
  static int getUrgencyLevel(DateTime deadline) {
    final now = DateTime.now();
    final difference = deadline.difference(now);
    
    if (difference.isNegative) return 3; // Overdue
    if (difference.inDays <= 1) return 2; // Urgent (1 day or less)
    if (difference.inDays <= 7) return 1; // Warning (1 week or less)
    return 0; // Normal
  }

  /// Get urgency color based on deadline
  static Color getUrgencyColor(DateTime deadline) {
    switch (getUrgencyLevel(deadline)) {
      case 3: return const Color(0xFFDC2626); // Red - Overdue
      case 2: return const Color(0xFFF59E0B); // Orange - Urgent
      case 1: return const Color(0xFFEAB308); // Yellow - Warning
      default: return const Color(0xFF10B981); // Green - Normal
    }
  }
}
