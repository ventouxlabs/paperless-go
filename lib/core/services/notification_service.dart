import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../l10n/l10n.dart';

// The upload task can finish after the screen that started it is gone.
AppLocalizations notificationStrings(List<Locale> locales) =>
    deviceStrings(locales);

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static int _nextId = 0;

  static Future<void> initialize() async {
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(initSettings);
    _initialized = true;
  }

  static Future<void> showUploadComplete() => _showUpload(success: true);

  static Future<void> showUploadFailed() => _showUpload(success: false);

  /// For an upload that failed and now waits in the upload queue.
  static Future<void> showUploadKept() =>
      _showUpload(success: false, kept: true);

  static Future<void> _showUpload({
    required bool success,
    bool kept = false,
  }) async {
    final strings = notificationStrings(
      WidgetsBinding.instance.platformDispatcher.locales,
    );
    final (title, body) = switch ((success, kept)) {
      (true, _) => (strings.uploadCompleteTitle, strings.uploadCompleteBody),
      (_, true) => (strings.uploadKeptTitle, strings.uploadKeptBody),
      _ => (strings.uploadFailedTitle, strings.uploadFailedBody),
    };
    final android = AndroidNotificationDetails(
      success ? 'upload_complete' : 'upload_status',
      success ? strings.uploadCompleteChannel : strings.uploadStatusChannel,
      channelDescription: success
          ? strings.uploadCompleteChannelDescription
          : strings.uploadStatusChannelDescription,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );

    await _plugin.show(
      _nextId++,
      title,
      body,
      NotificationDetails(android: android),
    );
  }
}
