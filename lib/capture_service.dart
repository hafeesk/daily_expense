import 'dart:async';

import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:notification_listener_service/notification_event.dart';
import 'package:notification_listener_service/notification_listener_service.dart';
import 'package:permission_handler/permission_handler.dart';

import 'store.dart';

/// Reads bank SMS from the inbox and listens to card-app notifications.
class CaptureService {
  CaptureService._();
  static final CaptureService instance = CaptureService._();

  StreamSubscription<ServiceNotificationEvent>? _sub;
  bool _scanning = false;

  /// Returns number of new transactions found, or -1 if permission denied.
  Future<int> scanSms({bool askPermission = true, int days = 45}) async {
    if (_scanning) return 0;
    if (askPermission) {
      final status = await Permission.sms.request();
      if (!status.isGranted) return -1;
    } else if (!await Permission.sms.isGranted) {
      return 0;
    }
    _scanning = true;
    var added = 0;
    try {
      final msgs = await SmsQuery().querySms(kinds: [SmsQueryKind.inbox], count: 400);
      final cutoff = DateTime.now().subtract(Duration(days: days));
      for (final m in msgs) {
        final body = m.body ?? '';
        final date = m.date ?? DateTime.now();
        if (body.isEmpty || date.isBefore(cutoff)) continue;
        final key = 'sms:${m.address}:${date.millisecondsSinceEpoch}';
        final ok = AppStore.instance.captureFromText(
          body,
          source: 'sms',
          date: date,
          key: key,
          sender: m.address,
        );
        if (ok) added++;
      }
    } finally {
      _scanning = false;
    }
    return added;
  }

  Future<bool> notificationsEnabled() async {
    try {
      return await NotificationListenerService.isPermissionGranted();
    } catch (_) {
      return false;
    }
  }

  Future<bool> enableNotifications() async {
    final ok = await NotificationListenerService.requestPermission();
    if (ok) await listen();
    return ok;
  }

  Future<void> listen() async {
    if (_sub != null) return;
    if (!await notificationsEnabled()) return;
    _sub = NotificationListenerService.notificationsStream.listen((e) {
      if (e.hasRemoved == true) return;
      final text = '${e.title ?? ''} ${e.content ?? ''}'.trim();
      if (text.isEmpty) return;
      final key = 'ntf:${e.packageName}:${text.hashCode}';
      AppStore.instance.captureFromText(
        text,
        source: 'notification',
        date: DateTime.now(),
        key: key,
        sender: e.packageName,
      );
    });
  }
}
