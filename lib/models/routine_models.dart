class RoutineItem {
  final String id;
  final int notificationSeed;
  final String title;
  final String category; // 'Routine', 'Treatment', 'Mask'
  final List<String> days; // ['Monday', 'Wednesday', ...]
  final String time; // format 'HH:mm' (bebas 00:00 - 23:59)
  final bool isReminderActive;
  final bool isDone;

  const RoutineItem({
    required this.id,
    this.notificationSeed = 0,
    required this.title,
    required this.category,
    required this.days,
    required this.time,
    this.isReminderActive = true,
    this.isDone = false,
  });

  int get hour {
    final parts = time.split(':');
    final parsed = int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? 7;
    return parsed.clamp(0, 23);
  }

  String get periodLabel => periodLabelFromHour(hour);

  static String periodLabelFromHour(int hour) {
    if (hour >= 4 && hour < 11) return 'Pagi';
    if (hour >= 11 && hour < 15) return 'Siang';
    if (hour >= 15 && hour < 18) return 'Sore';
    return 'Malam';
  }

  RoutineItem copyWith({
    String? title,
    String? category,
    List<String>? days,
    String? time,
    bool? isReminderActive,
    bool? isDone,
  }) {
    return RoutineItem(
      id: id,
      notificationSeed: notificationSeed,
      title: title ?? this.title,
      category: category ?? this.category,
      days: days ?? this.days,
      time: time ?? this.time,
      isReminderActive: isReminderActive ?? this.isReminderActive,
      isDone: isDone ?? this.isDone,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'notification_seed': notificationSeed,
      'title': title,
      'category': category,
      'days': days,
      'time': time,
      'is_reminder_active': isReminderActive,
      'is_done': isDone,
    };
  }

  factory RoutineItem.fromMap(Map map) {
    final rawDays = map['days'];
    final parsedDays = rawDays is List
        ? rawDays.map((e) => e.toString()).toList()
        : <String>[
            'Monday',
            'Tuesday',
            'Wednesday',
            'Thursday',
            'Friday',
            'Saturday',
            'Sunday',
          ];

    return RoutineItem(
      id: map['id']?.toString() ?? '',
      notificationSeed: (map['notification_seed'] as num?)?.toInt() ?? 0,
      title: map['title']?.toString() ?? '',
      category: map['category']?.toString() ?? 'Routine',
      days: parsedDays,
      time: map['time']?.toString() ?? '07:00',
      isReminderActive: map['is_reminder_active'] == true,
      isDone: map['is_done'] == true,
    );
  }
}

class HistoryItem {
  final String id;
  final String title;
  final String note;
  final DateTime createdAt;

  const HistoryItem({
    required this.id,
    required this.title,
    required this.note,
    required this.createdAt,
  });

  factory HistoryItem.fromMap(Map map) {
    final rawDate = map['created_at']?.toString() ?? '';
    return HistoryItem(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      note: map['note']?.toString() ?? '',
      createdAt: DateTime.tryParse(rawDate)?.toLocal() ?? DateTime.now(),
    );
  }
}