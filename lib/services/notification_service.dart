import 'dart:async';
import 'dart:ui' show Color;
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../models/routine_models.dart';
import 'routine_service.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  /// Warna aksen notifikasi Android (pink sakura SmartSkincare).
  static const int accentColorValue = 0xFFE06388;

  static const String _channelId = 'smart_skincare_reminders';
  static const String _channelName = 'Pengingat Skincare';
  static const String _channelDescription =
      'Notifikasi jadwal skincare harian agar rutinitas tidak terlewat.';
  static const int _testNotificationId = 1;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  final ValueNotifier<int> revision = ValueNotifier<int>(0);
  final Set<String> _firedKeys = {};

  List<RoutineItem> _cachedRoutines = [];
  Timer? _inAppTimer;
  void Function(RoutineItem item)? _onInAppTrigger;

  bool _initialized = false;
  bool _hasPromptedPermission = false;
  Future<void> _syncQueue = Future<void>.value();

  /// True jika berjalan di HP Android/iOS (mendukung alarm latar belakang).
  bool get isMobileAlarmPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Inisialisasi zona waktu lokal dan plugin notifikasi native.
  Future<void> init() async {
    if (_initialized || !isMobileAlarmPlatform) return;

    try {
      _configureLocalTimeZone();

      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (_) {
          revision.value++;
        },
      );

      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: _channelDescription,
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          ),
        );
      }

      _initialized = true;
    } catch (e) {
      debugPrint('Gagal inisialisasi notifikasi: $e');
    }
  }

  /// Meminta izin tampil notifikasi (Android 13+ dan iOS).
  Future<bool> requestPermissions({bool force = false}) async {
    if (!isMobileAlarmPlatform) return false;
    if (_hasPromptedPermission && !force) return true;
    _hasPromptedPermission = true;

    await init();
    if (!_initialized) return false;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final granted = await androidPlugin?.requestNotificationsPermission();
        return granted ?? false;
      }

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        final granted = await iosPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
    } catch (e) {
      debugPrint('Gagal meminta izin notifikasi: $e');
    }
    return false;
  }

  /// Opsional: membuka pengaturan izin Exact Alarm Android 12+/14+.
  Future<bool> requestExactAlarmPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    await init();
    if (!_initialized) return false;

    try {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final canExact =
          await androidPlugin?.canScheduleExactNotifications() ?? false;
      if (canExact) return true;
      return await androidPlugin?.requestExactAlarmsPermission() ?? false;
    } catch (e) {
      debugPrint('Gagal meminta izin exact alarm: $e');
      return false;
    }
  }

  /// Kirim 1 notifikasi instan ke status bar untuk mengetes tampilan & izin di HP.
  Future<void> showTestNotification() async {
    if (!isMobileAlarmPlatform) return;
    await init();
    if (!_initialized) return;

    await requestPermissions(force: true);
    const title = 'Tes Notifikasi SmartSkincare 🌸';
    const body =
        'Notifikasi berhasil aktif! Pengingat skincare kamu siap muncul di jam yang diatur.';

    await _plugin.show(
      id: _testNotificationId,
      title: title,
      body: body,
      notificationDetails: _buildNotificationDetails(body),
    );
  }

  /// Label kecil di header pop-up pengingat.
  String buildCuteBadge(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('mask')) return 'MASKER TIME ✨';
    if (lower.contains('sun') ||
        lower.contains('spf') ||
        lower.contains('pagi')) {
      return 'MORNING GLOW ☀️';
    }
    if (lower.contains('night') || lower.contains('malam')) {
      return 'NIGHT RITUAL 🌙';
    }
    return 'TING! WAKTUNYA GLOWING 🌸';
  }

  /// Judul lucu untuk pop-up in-app.
  String buildCuteTitle(RoutineItem item) {
    final lower = item.category.toLowerCase();
    if (lower.contains('mask')) return 'Waktunya Maskeran!';
    if (lower.contains('clean') ||
        lower.contains('wash') ||
        lower.contains('sabun')) {
      return 'Cuci Muka Dulu Yuk!';
    }
    if (lower.contains('sun') ||
        lower.contains('spf') ||
        lower.contains('pagi')) {
      return 'Jangan Lupa SPF Ya!';
    }
    if (lower.contains('night') || lower.contains('malam')) {
      return 'Skincare Sebelum Bobok~';
    }
    if (lower.contains('serum') ||
        lower.contains('toner') ||
        lower.contains('essence')) {
      return 'Saatnya Nutrisi Kulit!';
    }
    if (lower.contains('moist') ||
        lower.contains('cream') ||
        lower.contains('pelembap')) {
      return 'Kunci Lembap Dulu!';
    }
    return 'Rawat Kulit Yuk!';
  }

  /// Pesan manis sesuai kategori rutinitas.
  String buildCuteMessage(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('mask')) {
      return 'Waktunya maskeran santai biar wajah makin rileks & glowing~';
    }
    if (lower.contains('clean') ||
        lower.contains('wash') ||
        lower.contains('sabun')) {
      return 'Cuci muka dulu yuk biar debu & minyak kabur semua!';
    }
    if (lower.contains('sun') ||
        lower.contains('spf') ||
        lower.contains('pagi')) {
      return 'Pakai sunscreen dulu biar kulit tetap terlindung & cerah seharian!';
    }
    if (lower.contains('night') || lower.contains('malam')) {
      return 'Ritual malam dulu ya sebelum bobok cantik~';
    }
    if (lower.contains('serum') ||
        lower.contains('toner') ||
        lower.contains('essence')) {
      return 'Saatnya kasih nutrisi manis biar kulitmu makin happy!';
    }
    if (lower.contains('moist') ||
        lower.contains('cream') ||
        lower.contains('pelembap')) {
      return 'Kunci kelembapan dulu biar pipi makin kenyal & lembut!';
    }
    return 'Kulitmu udah kangen dirawat nih, yuk sebentar aja!';
  }

  /// Judul siap pakai untuk banner notifikasi Android/iOS.
  String buildNotificationTitle(RoutineItem item) {
    return '${buildCuteTitle(item)} 🌸';
  }

  /// Isi teks singkat siap pakai untuk banner notifikasi Android/iOS.
  String buildNotificationBody(RoutineItem item) {
    return 'Saatnya "${item.title}" (${item.time}) — ${buildCuteMessage(item.category)}';
  }

  void startInAppWatcher(void Function(RoutineItem item) onTrigger) {
    _onInAppTrigger = onTrigger;
    _inAppTimer?.cancel();
    _inAppTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _checkNow(),
    );
    _checkNow();
  }

  void stopInAppWatcher() {
    _inAppTimer?.cancel();
    _inAppTimer = null;
    _onInAppTrigger = null;
  }

  Future<void> syncRoutines(List<RoutineItem> routines) async {
    final snapshot = List<RoutineItem>.from(routines);
    _cachedRoutines = snapshot;

    if (!isMobileAlarmPlatform) return;

    _syncQueue = _syncQueue
        .then((_) => _syncNativeAlarms(snapshot))
        .catchError((e) => debugPrint('Gagal sinkronisasi alarm: $e'));
    return _syncQueue;
  }

  Future<void> clearAll() async {
    _cachedRoutines = [];
    _firedKeys.clear();
    revision.value++;

    if (!isMobileAlarmPlatform) return;
    await init();
    if (!_initialized) return;

    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('Gagal menghapus notifikasi: $e');
    }
  }

  Future<void> _syncNativeAlarms(List<RoutineItem> routines) async {
    await init();
    if (!_initialized) return;

    final hasActiveReminder =
        routines.any((item) => item.isReminderActive && !item.isDone);
    if (hasActiveReminder && !_hasPromptedPermission) {
      await requestPermissions();
    }

    // Hapus jadwal pending lama saja (notif yang sudah tampil di bar tidak ikut terhapus)
    final pending = await _plugin.pendingNotificationRequests();
    for (final request in pending) {
      await _plugin.cancel(id: request.id);
    }

    if (!hasActiveReminder) return;

    final scheduleMode = await _resolveAndroidScheduleMode();

    for (final item in routines) {
      if (!item.isReminderActive || item.isDone || item.days.isEmpty) continue;

      final parsedTime = _parseTime(item.time);
      final title = buildNotificationTitle(item);
      final body = buildNotificationBody(item);
      final details = _buildNotificationDetails(body);

      final uniqueWeekdays = item.days
          .map(RoutineService.weekdayFromName)
          .toSet();

      for (final weekday in uniqueWeekdays) {
        final notifId = _notificationIdFor(item, weekday);
        final scheduledDate = _nextInstanceOfWeekdayAndTime(
          weekday,
          parsedTime.hour,
          parsedTime.minute,
        );

        await _plugin.zonedSchedule(
          id: notifId,
          title: title,
          body: body,
          scheduledDate: scheduledDate,
          notificationDetails: details,
          androidScheduleMode: scheduleMode,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          payload: item.id,
        );
      }
    }
  }

  Future<AndroidScheduleMode> _resolveAndroidScheduleMode() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }

    try {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final canExact =
          await androidPlugin?.canScheduleExactNotifications() ?? false;
      if (canExact) {
        return AndroidScheduleMode.exactAllowWhileIdle;
      }
    } catch (_) {
      // Fallback ke inexact jika pengecekan tidak didukung perangkat
    }
    return AndroidScheduleMode.inexactAllowWhileIdle;
  }

  NotificationDetails _buildNotificationDetails(String body) {
    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.max,
      priority: Priority.high,
      color: const Color(accentColorValue),
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      styleInformation: BigTextStyleInformation(body),
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    return NotificationDetails(android: androidDetails, iOS: iosDetails);
  }

  void _configureLocalTimeZone() {
    tz_data.initializeTimeZones();
    final offset = DateTime.now().timeZoneOffset;

    final preferredZone = switch (offset.inMinutes) {
      420 => 'Asia/Jakarta', // WIB (UTC+7)
      480 => 'Asia/Makassar', // WITA (UTC+8)
      540 => 'Asia/Jayapura', // WIT (UTC+9)
      _ => null,
    };

    if (preferredZone != null) {
      try {
        tz.setLocalLocation(tz.getLocation(preferredZone));
        return;
      } catch (_) {
        // Lanjut ke pencocokan offset umum di bawah
      }
    }

    final nowUtc = DateTime.now().toUtc();
    for (final location in tz.timeZoneDatabase.locations.values) {
      if (tz.TZDateTime.from(nowUtc, location).timeZoneOffset == offset) {
        tz.setLocalLocation(location);
        return;
      }
    }

    tz.setLocalLocation(tz.UTC);
  }

  ({int hour, int minute}) _parseTime(String rawTime) {
    final parts = rawTime.trim().split(':');
    final hour = (parts.isNotEmpty ? int.tryParse(parts[0]) : null) ?? 7;
    final minute = (parts.length > 1 ? int.tryParse(parts[1]) : null) ?? 0;
    return (hour: hour.clamp(0, 23), minute: minute.clamp(0, 59));
  }

  tz.TZDateTime _nextInstanceOfWeekdayAndTime(
    int weekday,
    int hour,
    int minute,
  ) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    while (scheduled.weekday != weekday || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  int _notificationIdFor(RoutineItem item, int weekday) {
    final baseSeed = item.notificationSeed > 0
        ? item.notificationSeed % 200000000
        : _stableHash(item.id) % 200000000;
    final safeDay = weekday.clamp(1, 7) - 1;
    return 100 + (baseSeed * 7) + safeDay;
  }

  int _stableHash(String value) {
    var hash = 0;
    for (final unit in value.codeUnits) {
      hash = ((hash * 31) + unit) & 0x7FFFFFFF;
    }
    return hash;
  }

  void _checkNow() {
    final onTrigger = _onInAppTrigger;
    if (onTrigger == null || _cachedRoutines.isEmpty) return;

    final now = DateTime.now();
    final todayName = RoutineService.dayNameFromWeekday(now.weekday);
    final currentTime =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final dateKey = '${now.year}-${now.month}-${now.day}';

    for (final item in _cachedRoutines) {
      if (!item.isReminderActive || item.isDone) continue;
      if (!item.days.contains(todayName)) continue;
      if (item.time != currentTime) continue;

      final uniqueKey = '${item.id}_${dateKey}_$currentTime';
      if (_firedKeys.add(uniqueKey)) {
        onTrigger(item);
      }
    }
  }
}