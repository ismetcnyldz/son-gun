// Telefon bildirimleri: son güne 30, 7, 1 gün kala ve son gün sabahı
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'entitlement.dart';
import 'models.dart';
import 'i18n.dart';

class Notifier {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  /// Bildirimlerin geleceği saat (varsayılan 10:00)
  static int hour = 10;
  static int minute = 0;

  static Future<void> loadTime() async {
    final p = await SharedPreferences.getInstance();
    final t = p.getString('notify_time');
    if (t != null && t.contains(':')) {
      hour = int.tryParse(t.split(':')[0]) ?? 10;
      minute = int.tryParse(t.split(':')[1]) ?? 0;
    }
  }

  static Future<void> setTime(int h, int m, List<Item> items) async {
    hour = h;
    minute = m;
    final p = await SharedPreferences.getInstance();
    await p.setString('notify_time', '$h:$m');
    await rescheduleAll(items);
  }

  static String get timeText => '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  static NotificationDetails get _details => NotificationDetails(
    android: AndroidNotificationDetails(
      'hatirlatmalar',
      L('Hatırlatmalar'),
      channelDescription: L('Son tarih hatırlatmaları'),
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  static Future<void> init() async {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_notify'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  /// Bildirim izni iste (hoş geldin ekranında ve sonraki açılışlarda)
  static Future<bool> requestPermission() async {
    if (!_ready) return false;
    final android = await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    final ios = await _plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    return (android ?? false) || (ios ?? false);
  }

  /// Tüm bildirimleri silip baştan kurar (kayıt sayısı az olduğu için en güvenli yol).
  static Future<void> rescheduleAll(List<Item> items) async {
    if (!_ready) return;
    await _plugin.cancelAll();
    if (!entitlement.active) return; // deneme / abonelik bitince hatırlatma yok
    final now = tz.TZDateTime.now(tz.local);
    // Önce bütün hatırlatmaları topla, en yakından uzağa sırala.
    // iPhone en fazla 64 bekleyen bildirim tutar; en yakınlar kaybolmasın diye sıralı kuruyoruz.
    final all = <(tz.TZDateTime, String, String)>[];
    for (final it in items) {
      final first = it.nextDue();
      if (first == null) continue;
      // Aylık ödemelerde uygulama açılmasa da sonraki 3 ay hatırlatılsın
      final dues = it.kind.monthly && it.day != null
          ? [for (var k = 0; k < 3; k++) monthDay(first.year, first.month + k, it.day!)]
          : [first];
      for (final due in dues) {
        for (final off in it.kind.offsets) {
          final d = due.subtract(Duration(days: off));
          final when = tz.TZDateTime(tz.local, d.year, d.month, d.day, hour, minute);
          if (!when.isAfter(now)) continue;
          final body = off == 0
              ? L('Bugün son gün: {0}', [fmtDate(due)])
              : L('{0} gün kaldı · Son gün {1}', [off, fmtDate(due)]);
          all.add((when, it.title, body));
        }
      }
    }
    // Sadece denemedeyse: deneme bittikten sonraki hatırlatmalar kurulmasın, bitmeden 1 gün önce haber ver
    if (!entitlement.subscribed && entitlement.trialStart != null) {
      final end = entitlement.trialStart!.add(const Duration(days: Entitlement.trialDays));
      final endTz = tz.TZDateTime(tz.local, end.year, end.month, end.day, hour, minute);
      all.removeWhere((e) => !e.$1.isBefore(endTz));
      final warn = endTz.subtract(const Duration(days: 1));
      if (warn.isAfter(now)) {
        all.add((warn, L('Ücretsiz denemen yarın bitiyor'), L('Hatırlatmalar durmasın diye uygulamadan abone olabilirsin.')));
      }
    }
    all.sort((a, b) => a.$1.compareTo(b.$1));
    final limit = defaultTargetPlatform == TargetPlatform.iOS ? 60 : 400;
    var id = 1;
    for (final (when, title, body) in all.take(limit)) {
      try {
        await _plugin.zonedSchedule(
          id++,
          title,
          body,
          when,
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        );
      } catch (_) {/* tek bildirim hatası diğerlerini durdurmasın */}
    }
  }
}
