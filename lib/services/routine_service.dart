import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/routine_models.dart';
import 'notification_service.dart';

class RoutineService {
  SupabaseClient get _client => Supabase.instance.client;

  static const List<String> daysList = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> categoriesList = ['Routine', 'Treatment', 'Mask'];

  static String dayShortLabel(String day) {
    switch (day) {
      case 'Monday':
        return 'Sen';
      case 'Tuesday':
        return 'Sel';
      case 'Wednesday':
        return 'Rab';
      case 'Thursday':
        return 'Kam';
      case 'Friday':
        return 'Jum';
      case 'Saturday':
        return 'Sab';
      case 'Sunday':
        return 'Min';
      default:
        return day;
    }
  }

  static String dayNameFromWeekday(int weekday) {
    if (weekday >= 1 && weekday <= 7) {
      return daysList[weekday - 1];
    }
    return 'Monday';
  }

  static int weekdayFromName(String day) {
    final idx = daysList.indexOf(day);
    return idx >= 0 ? idx + 1 : DateTime.monday;
  }

  static String formatDaysSummary(List<String> days) {
    if (days.length >= 7) return 'Setiap Hari';
    if (days.isEmpty) return 'Belum pilih hari';
    return days.map(dayShortLabel).join(', ');
  }

  // --- VALIDASI INPUT ---
  static String? validateTitle(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Nama rutinitas tidak boleh kosong.';
    if (text.length < 2) return 'Minimal 2 karakter.';
    if (text.length > 50) return 'Maksimal 50 karakter.';
    return null;
  }

  String? get _userId => _client.auth.currentUser?.id;

  // --- CRUD ROUTINES (OTOMATIS SINKRON KE NOTIFIKASI HP) ---
  Future<List<RoutineItem>> getRoutines() async {
    final userId = _userId;
    if (userId == null) return [];

    final rows = await _client
        .from('routines')
        .select()
        .eq('user_id', userId)
        .order('time', ascending: true)
        .order('created_at', ascending: true);

    final items = rows.map((row) => RoutineItem.fromMap(row)).toList();
    try {
      await NotificationService.instance.syncRoutines(items);
    } catch (_) {
      // Jangan gagalkan pemuatan jadwal jika penjadwalan notifikasi bermasalah
    }
    return items;
  }

  Future<List<RoutineItem>> addRoutine({
    required String title,
    required String category,
    required List<String> days,
    required String time,
    required bool isReminderActive,
  }) async {
    final userId = _userId;
    if (userId == null) return [];

    await _client.from('routines').insert({
      'user_id': userId,
      'title': title.trim(),
      'category': category,
      'days': days,
      'time': time,
      'is_reminder_active': isReminderActive,
      'is_done': false,
    });

    return getRoutines();
  }

  Future<List<RoutineItem>> updateRoutine(RoutineItem updated) async {
    final userId = _userId;
    if (userId == null) return [];

    final prev = await _client
        .from('routines')
        .select('is_done')
        .eq('id', updated.id)
        .eq('user_id', userId)
        .maybeSingle();

    await _client
        .from('routines')
        .update({
          'title': updated.title.trim(),
          'category': updated.category,
          'days': updated.days,
          'time': updated.time,
          'is_reminder_active': updated.isReminderActive,
          'is_done': updated.isDone,
        })
        .eq('id', updated.id)
        .eq('user_id', userId);

    if (prev != null && prev['is_done'] == false && updated.isDone == true) {
      await addHistory(
        title: 'Rutinitas Selesai: ${updated.title.trim()}',
        note: '${updated.time} (${updated.periodLabel})',
      );
    }

    return getRoutines();
  }

  Future<List<RoutineItem>> deleteRoutine(String id) async {
    final userId = _userId;
    if (userId == null) return [];

    await _client
        .from('routines')
        .delete()
        .eq('id', id)
        .eq('user_id', userId);

    return getRoutines();
  }

  // --- SKINCARE HISTORY ---
  Future<List<HistoryItem>> getHistory() async {
    final userId = _userId;
    if (userId == null) return [];

    final rows = await _client
        .from('skincare_history')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(20);

    return rows.map((row) => HistoryItem.fromMap(row)).toList();
  }

  Future<void> addHistory({
    required String title,
    String note = '',
  }) async {
    final userId = _userId;
    if (userId == null) return;

    try {
      await _client.from('skincare_history').insert({
        'user_id': userId,
        'title': title.trim(),
        'note': note.trim(),
      });
    } catch (_) {
      // Jangan gagalkan alur utama jika pencatatan riwayat gagal
    }
  }
}