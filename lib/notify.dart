import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'fawaid.dart';
import 'store.dart';

/// The library's alerts while the app is closed, on the iPhone and on Android alike:
/// the daily reading time, the saying of the day, the review that is due, and a word after days away.
/// They are set for the coming week each time the app opens or a setting changes.
class Notify extends ChangeNotifier {
  Notify._();
  static final Notify i = Notify._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  /// Whether the phone lets the app show alerts (asked again each time the alerts page opens).
  bool allowed = true;

  /// Whether the phone's question was already shown once.
  static bool asked = false;

  static bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  static bool get supported => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  static void Function(String where)? _onOpen;
  static String? _pending;

  /// The shell tells where a touched alert should lead.
  static void attach(void Function(String where) f) {
    _onOpen = f;
    final p = _pending;
    _pending = null;
    if (p != null) Future.delayed(const Duration(milliseconds: 600), () => f(p));
  }

  static void _tapped(String? payload) {
    if (payload == null || payload.isEmpty) return;
    final f = _onOpen;
    if (f != null) {
      f(payload);
    } else {
      _pending = payload;
    }
  }

  static Future<void> init() async {
    if (!supported || _ready) return;
    try {
      tzdata.initializeTimeZones();
      await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          // the question is asked when an alert is first turned on, never over the first page
          iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
        ),
        onDidReceiveNotificationResponse: (r) => _tapped(r.payload),
      );
      try {
        final l = await _plugin.getNotificationAppLaunchDetails();
        if (l?.didNotificationLaunchApp == true) _tapped(l?.notificationResponse?.payload);
      } catch (_) {}
      _ready = true;
      try {
        asked = (await SharedPreferences.getInstance()).getBool('notifyAsked') ?? false;
      } catch (_) {}
      await i.check();
      await sync();
      // the phone's question is shown once, a little after the library first opens (never over the
      // pictures taken for the stores), so the saying of the day reaches him without a search in the settings
      const filming = bool.fromEnvironment('SHOTS');
      if (!asked && !i.allowed && !filming) {
        Future.delayed(const Duration(seconds: 6), ask);
      }
    } catch (_) {}
  }

  /// Asks the phone whether alerts are allowed, without showing its question.
  Future<void> check() async {
    if (!supported || !_ready) return;
    try {
      bool? ok;
      if (_android) {
        ok = await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.areNotificationsEnabled();
      } else {
        final p = await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.checkPermissions();
        ok = p?.isEnabled;
      }
      final v = ok ?? true;
      if (v != allowed) {
        allowed = v;
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Shows the phone's own question (once; after a refusal the phone's settings decide).
  static Future<bool> ask() async {
    if (!supported) return false;
    if (!_ready) await init();
    var ok = false;
    try {
      if (_android) {
        ok = await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission() ?? true;
      } else {
        ok = await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, sound: true, badge: true) ?? false;
      }
    } catch (_) {}
    asked = true;
    try {
      (await SharedPreferences.getInstance()).setBool('notifyAsked', true);
    } catch (_) {}
    i.allowed = ok;
    i.notifyListeners();
    if (ok) await sync();
    return ok;
  }

  static Timer? _again;

  /// Sets the alerts again a moment later (many changes in a row are gathered into one).
  static void later() {
    if (!supported) return;
    _again?.cancel();
    _again = Timer(const Duration(seconds: 2), sync);
  }

  static const _readBase = 100, _faidaBase = 200, _reviewId = 300, _backId = 310;
  static const _days = 7;

  /// A kind of alert: its channel on Android (the reader can silence each kind from the phone's settings).
  static (String, String, String) _kind(String id, String name, String about) => (id, name, about);

  static Future<void> _at(int id, DateTime at, String title, String text, (String, String, String) kind, String payload) => _plugin.zonedSchedule(
        id,
        title,
        text,
        tz.TZDateTime.from(at.toUtc(), tz.UTC),
        NotificationDetails(
          // the whole text shows when the alert is pulled open
          android: AndroidNotificationDetails(kind.$1, kind.$2,
              channelDescription: kind.$3, importance: Importance.high, priority: Priority.high, styleInformation: BigTextStyleInformation(text)),
          iOS: const DarwinNotificationDetails(presentAlert: true, presentSound: true, presentBanner: true, presentList: true),
        ),
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );

  /// Removes what was set and sets the coming week again from the reader's choices.
  static Future<void> sync() async {
    if (!supported || !_ready) return;
    final st = Store.i;
    try {
      for (var d = 0; d < _days; d++) {
        await _plugin.cancel(_readBase + d);
        await _plugin.cancel(_faidaBase + d);
      }
      await _plugin.cancel(_reviewId);
      await _plugin.cancel(_backId);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      // the daily reading time: not today if he has read already
      if (st.dailyMinutes >= 0) {
        final d = _kind('reading', 'وقت القراءة', 'تذكير يومي بوقت القراءة الذي اخترته');
        for (var k = 0; k < _days; k++) {
          final at = today.add(Duration(days: k, minutes: st.dailyMinutes));
          if (!at.isAfter(now) || (k == 0 && st.readToday())) continue;
          await _at(_readBase + k, at, 'حان وقت القراءة', 'افتح كتابك وأكمل من حيث وقفت.', d, 'read');
        }
      }

      // the saying of the day, the same one the home page shows on that day
      if (st.faidaNotify && Fawaid.all.isNotEmpty) {
        final d = _kind('faida', 'فائدة اليوم', 'قول من أقوال العلماء كل يوم');
        final day0 = DateTime.utc(now.year, now.month, now.day).millisecondsSinceEpoch ~/ 86400000;
        for (var k = 0; k < _days; k++) {
          final at = today.add(Duration(days: k, minutes: st.faidaMinutes));
          if (!at.isAfter(now)) continue;
          final f = Fawaid.all[(day0 + k) % Fawaid.all.length];
          final t = f.text.length > 260 ? '${f.text.substring(0, 260)}…' : f.text;
          await _at(_faidaBase + k, at, 'فائدة اليوم · ${f.scholar.short}', '«$t»', d, 'faida');
        }
      }

      // the review of what he keeps in «احفظ وراجِع», when the next of it is due
      if (st.reviewNotify && st.review.isNotEmpty) {
        var next = st.review.values.map((r) => r[1]).reduce((a, b) => a < b ? a : b);
        if (next <= now.millisecondsSinceEpoch) {
          next = DateTime(now.year, now.month, now.day + 1, 9).millisecondsSinceEpoch;
        }
        await _at(_reviewId, DateTime.fromMillisecondsSinceEpoch(next), 'احفظ وراجِع', 'حان موعد مراجعة بعض ما حفظتَه من الفوائد.',
            _kind('review', 'المراجعة', 'تنبيه بموعد مراجعة ما حفظته'), 'review');
      }

      // a quiet word after three days without opening the library
      if (st.backNotify) {
        final at = DateTime(now.year, now.month, now.day + 3, 20);
        await _at(_backId, at, 'مكتبة العلماء السلفية', 'مرّت أيام لم تقرأ فيها. صفحة واحدة اليوم خير من لا شيء.',
            _kind('back', 'تذكير العودة', 'تذكير بعد أيام من الانقطاع عن القراءة'), 'read');
      }
    } catch (_) {}
  }
}
