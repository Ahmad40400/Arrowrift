import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../economy/economy_config.dart';
import '../providers/game_provider.dart';
import 'settings_store.dart';

class _Plan {
  final DateTime when;
  final int priority; // chhota number = zyada zaroori
  final String title, body;
  const _Plan(this.when, this.priority, this.title, this.body);
}

/// Free local notification system. Rules:
///  - din mein zyada se zyada [maxPerDay], kam az kam [minGapHours] ke faasle par
///  - raat 10 se subah 10 tak khamoshi
///  - zyada zaroori pehle: streak/claim/comeback > event ending > new event
///    > daily gift > arcade
/// Har baar app khulne/band hone par player ki taaza state se schedule banta hai.
class NotificationService {
  NotificationService._();

  /// TEST ke liye true karein: reminder 1 minute baad aayega.
  static const bool testMode = false;
  static const int maxPerDay = 2;
  static const int minGapHours = 3;
  static const String _prefKey = 'notifications_enabled';

  /// main.dart se set hota hai.
  static GameProvider? game;

  /// Settings wala on/off button.
  static bool enabled = true;

  static Future<void> setEnabled(bool value) async {
    enabled = value;
    await SettingsStore.write(_prefKey, value);
    await reschedule();
  }

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static bool _busy = false;
  static bool _again = false;

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// runApp se pehle call hota hai, taake switch sahi value dikhaye.
  static Future<void> loadSettings() async {
    enabled = await SettingsStore.read(_prefKey);
  }

  static Future<void> init() async {
    try {
      if (!_supported) return;
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/launcher_icon'),
          iOS: DarwinInitializationSettings(),
        ),
      );
      _ready = true;
      // Android 13+ par permission popup
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      await reschedule();
    } catch (e) {
      // Notification fail ho to bhi game chalti rahe
      debugPrint('Notifications init failed: $e');
    }
  }

  static Future<void> reschedule() async {
    if (!_ready) return;
    if (_busy) {
      _again = true; // chalte kaam ke baad dobara banao
      return;
    }
    _busy = true;
    try {
      await _plugin.cancelAll();
      if (!enabled) return;
      final now = DateTime.now();
      final chosen = _pick(_buildPlans(now), now);
      for (int i = 0; i < chosen.length; i++) {
        final p = chosen[i];
        await _schedule(100 + i, p.title, p.body, p.when);
      }
      if (testMode) {
        await _schedule(
          999,
          'Test reminder',
          'Schedule system chal raha hai.',
          now.add(const Duration(minutes: 1)),
        );
      }
    } catch (e) {
      debugPrint('Notification schedule failed: $e');
    } finally {
      _busy = false;
      if (_again) {
        _again = false;
        reschedule();
      }
    }
  }

  // ------------------------------------------------------------ RULES
  static List<_Plan> _buildPlans(DateTime now) {
    final plans = <_Plan>[];
    DateTime at(int dayOffset, int hour) =>
        DateTime(now.year, now.month, now.day + dayOffset, hour);

    // 1) Comeback (inactivity)
    const comeback = [
      (
        2,
        'Your arrows are waiting!',
        'It has been 2 days. Come back and clear a level.',
      ),
      (5, 'We miss you!', 'New challenges are ready for you in Arrowrift.'),
      (10, 'Ready for a comeback?', 'A quick puzzle is just one tap away.'),
    ];
    for (final (days, title, body) in comeback) {
      plans.add(_Plan(_daytime(now.add(Duration(days: days))), 1, title, body));
    }

    // 2) Naye events (agle 10)
    const int epoch = 1700000000000; // EventConfig.getActiveEvent jaisa
    const int length = EventConfig.eventDurationHours * 3600 * 1000;
    final int current = (now.millisecondsSinceEpoch - epoch) ~/ length;
    for (int i = 1; i <= 10; i++) {
      final int startMs = epoch + (current + i) * length;
      final event = EventConfig.getActiveEvent(startMs);
      plans.add(
        _Plan(
          _daytime(DateTime.fromMillisecondsSinceEpoch(startMs)),
          3,
          'New event: ${event.title}',
          '${event.description}. Play now and win rewards!',
        ),
      );
    }

    final g = game;
    if (g == null) return plans;
    final int today = g.todayStamp;

    // 3) Streak bachao (shaam 7 baje)
    if (g.streakCount > 0) {
      plans.add(
        _Plan(
          at(g.streakClaimedToday ? 1 : 0, 19),
          1,
          'Save your streak!',
          'Claim today\'s reward to keep your ${g.streakCount} day streak.',
        ),
      );
    }

    // 4) Chalu event: claim karo / khatam hone wala hai
    final event = g.currentEvent;
    if (event != null &&
        g.isEventActive &&
        !g.claimedEventIds.contains(event.id)) {
      final end = DateTime.fromMillisecondsSinceEpoch(
        epoch + (current + 1) * length,
      );
      final bool done = g.eventProgress >= event.target;
      plans.add(
        _Plan(
          _beforeDeadline(end.subtract(const Duration(hours: 7))),
          done ? 1 : 2,
          done ? 'Claim your event reward!' : 'Event ending soon',
          done
              ? '${event.title} is complete. Claim it before it closes.'
              : '${event.title}: ${g.eventProgress}/${event.target} done. Finish it!',
        ),
      );
    }

    // 5) Daily gift aur Daily Challenge (aaj aur kal, ek hi notification)
    for (int d = 0; d <= 1; d++) {
      final bool giftDone = d == 0 && g.lastLuckyDrawDate == today;
      final bool challengeDone = d == 0 && g.lastDailyCompletedDate == today;
      if (giftDone && challengeDone) continue;
      plans.add(
        _Plan(
          at(d, 13),
          4,
          'Daily rewards are ready',
          'Open your daily gift and try the Daily Challenge.',
        ),
      );
    }

    // 6) Arcade plays reset (sirf jab saare plays khatam hue hon)
    if (g.lastMinigameDate == today &&
        g.dailyMinigamesPlayed >= g.minigameDailyLimit) {
      plans.add(
        _Plan(
          at(1, 11),
          5,
          'Arcade is open again',
          'Your ${g.minigameDailyLimit} daily plays are back.',
        ),
      );
    }
    return plans;
  }

  // Har din ke sab se zaroori [maxPerDay] chuno, aapas mein faasla rakh kar.
  static List<_Plan> _pick(List<_Plan> plans, DateTime now) {
    plans.sort(
      (a, b) => a.priority != b.priority
          ? a.priority.compareTo(b.priority)
          : a.when.compareTo(b.when),
    );
    final chosen = <_Plan>[];
    for (final p in plans) {
      if (!p.when.isAfter(now.add(const Duration(minutes: 5)))) continue;
      final sameDay = chosen.where(
        (c) =>
            c.when.year == p.when.year &&
            c.when.month == p.when.month &&
            c.when.day == p.when.day,
      );
      if (sameDay.length >= maxPerDay) continue;
      if (sameDay.any(
        (c) => c.when.difference(p.when).inMinutes.abs() < minGapHours * 60,
      )) {
        continue;
      }
      chosen.add(p);
    }
    return chosen;
  }

  // Deadline wali reminder raat mein ho to pehle (9pm) bhejo, baad mein nahi.
  static DateTime _beforeDeadline(DateTime t) {
    if (t.hour >= 22) return DateTime(t.year, t.month, t.day, 21);
    if (t.hour < 10) return DateTime(t.year, t.month, t.day - 1, 21);
    return t;
  }

  // Raat ko notification na aaye: 10pm se 10am wali subah 10 baje jaye.
  static DateTime _daytime(DateTime t) {
    if (t.hour >= 22) return DateTime(t.year, t.month, t.day + 1, 10);
    if (t.hour < 10) return DateTime(t.year, t.month, t.day, 10);
    return t;
  }

  static Future<void> _schedule(
    int id,
    String title,
    String body,
    DateTime when,
  ) {
    return _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when.toUtc(), tz.UTC),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'arrowrift_reminders',
          'Reminders & Events',
          channelDescription: 'Comeback reminders and new event alerts',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      // inexact: exact alarm ki special permission nahi chahiye
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}
