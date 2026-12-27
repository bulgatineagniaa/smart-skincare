import 'package:flutter/material.dart';
import '../models/routine_models.dart';
import '../services/notification_service.dart';
import '../services/routine_service.dart';

class RoutineTabScreen extends StatefulWidget {
  const RoutineTabScreen({super.key});

  @override
  State<RoutineTabScreen> createState() => _RoutineTabScreenState();
}

class _RoutineTabScreenState extends State<RoutineTabScreen> {
  final RoutineService _service = RoutineService();

  List<RoutineItem> _routines = [];
  String _selectedDayFilter = 'All';
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    NotificationService.instance.revision.addListener(_onExternalChange);
    _loadRoutines();
  }

  @override
  void dispose() {
    NotificationService.instance.revision.removeListener(_onExternalChange);
    super.dispose();
  }

  void _onExternalChange() {
    _loadRoutines(showLoading: false);
  }

  Future<void> _loadRoutines({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final items = await _service.getRoutines();
      await NotificationService.instance.syncRoutines(items);
      if (!mounted) return;
      setState(() {
        _routines = items;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat rutinitas: $e';
        _isLoading = false;
      });
    }
  }

  List<RoutineItem> get _filteredRoutines {
    if (_selectedDayFilter == 'All') return _routines;
    return _routines
        .where((item) => item.days.contains(_selectedDayFilter))
        .toList();
  }

  Future<void> _openForm({RoutineItem? existing}) async {
    final result = await showModalBottomSheet<_RoutineFormResult>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _RoutineFormSheet(existing: existing),
    );

    if (result == null || !mounted) return;

    try {
      final updatedList = existing == null
          ? await _service.addRoutine(
              title: result.title,
              category: result.category,
              days: result.days,
              time: result.time,
              isReminderActive: result.isReminderActive,
            )
          : await _service.updateRoutine(
              existing.copyWith(
                title: result.title,
                category: result.category,
                days: result.days,
                time: result.time,
                isReminderActive: result.isReminderActive,
              ),
            );

      await NotificationService.instance.syncRoutines(updatedList);
      if (!mounted) return;
      setState(() => _routines = updatedList);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null
                ? 'Rutinitas ditambahkan (pengingat ${result.time}).'
                : 'Rutinitas diperbarui.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan rutinitas: $e')),
      );
    }
  }

  Future<void> _toggleDone(RoutineItem item, bool value) async {
    try {
      final updatedList = await _service.updateRoutine(
        item.copyWith(isDone: value),
      );
      await NotificationService.instance.syncRoutines(updatedList);
      if (!mounted) return;
      setState(() => _routines = updatedList);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui status selesai: $e')),
      );
    }
  }

  Future<void> _toggleReminder(RoutineItem item, bool value) async {
    try {
      final updatedList = await _service.updateRoutine(
        item.copyWith(isReminderActive: value),
      );
      await NotificationService.instance.syncRoutines(updatedList);
      if (!mounted) return;
      setState(() => _routines = updatedList);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value
                ? 'Pengingat ${item.title} aktif pukul ${item.time}.'
                : 'Pengingat ${item.title} dimatikan.',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengubah status pengingat: $e')),
      );
    }
  }

  Future<void> _confirmDelete(RoutineItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus Rutinitas'),
        content: Text('Yakin ingin menghapus "${item.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) return;

    try {
      final updatedList = await _service.deleteRoutine(item.id);
      await NotificationService.instance.syncRoutines(updatedList);
      if (!mounted) return;
      setState(() => _routines = updatedList);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rutinitas berhasil dihapus.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus rutinitas: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeCount =
        _routines.where((item) => item.isReminderActive && !item.isDone).length;
    final items = _filteredRoutines;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: const Color(0xFFE06388),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Routine & Alarm',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4A2535),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$activeCount pengingat aktif dari ${_routines.length} jadwal',
                  style: const TextStyle(color: Colors.black54, fontSize: 13),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCE4EC),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFF3D1DC),
                    ),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.white,
                        child: Icon(
                          Icons.notifications_active_rounded,
                          color: Color(0xFFE06388),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          activeCount > 0
                              ? 'Konsistensi itu kunci kulit sehat! $activeCount pengingat siap menyapamu tepat waktu ✨'
                              : 'Atur pengingat harianmu biar nggak ada jadwal skincare yang terlewat ✨',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF4A2535),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _dayChip('All', 'Semua'),
                ...RoutineService.daysList.map(
                  (day) => _dayChip(day, RoutineService.dayShortLabel(day)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.red),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: _loadRoutines,
                                child: const Text('Coba Lagi'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : items.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.alarm_add_outlined,
                                    size: 56,
                                    color: Color(0xFFE97499),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    _selectedDayFilter == 'All'
                                        ? 'Belum ada rutinitas skincare.\nTekan tombol + Tambah untuk membuat jadwal & alarm pertamamu.'
                                        : 'Tidak ada jadwal pada hari ${RoutineService.dayShortLabel(_selectedDayFilter)}.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.black54,
                                      height: 1.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: () => _loadRoutines(showLoading: false),
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
                              itemCount: items.length,
                              itemBuilder: (context, index) {
                                final item = items[index];
                                return _buildRoutineCard(item);
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _dayChip(String value, String label) {
    final selected = _selectedDayFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _selectedDayFilter = value),
      ),
    );
  }

  IconData _periodIcon(String periodLabel) {
    switch (periodLabel) {
      case 'Pagi':
        return Icons.wb_sunny_outlined;
      case 'Siang':
        return Icons.light_mode_outlined;
      case 'Sore':
        return Icons.wb_twilight_outlined;
      default:
        return Icons.nightlight_outlined;
    }
  }

  Widget _buildRoutineCard(RoutineItem item) {
    final periodLabel = item.periodLabel;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: item.isDone
              ? Colors.green.withValues(alpha: 0.4)
              : const Color(0xFFF3D1DC),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Checkbox(
            value: item.isDone,
            onChanged: (val) {
              if (val != null) _toggleDone(item, val);
            },
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: item.isDone ? Colors.grey : const Color(0xFF4A2535),
                    decoration:
                        item.isDone ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _miniBadge(
                      icon: Icons.access_time,
                      text: item.time,
                      bgColor: const Color(0xFFFCE4EC),
                      fgColor: const Color(0xFFE06388),
                    ),
                    _miniBadge(
                      icon: _periodIcon(periodLabel),
                      text: periodLabel,
                      bgColor: Colors.grey.shade100,
                      fgColor: Colors.black87,
                    ),
                    _miniBadge(
                      icon: Icons.spa_outlined,
                      text: item.category,
                      bgColor: Colors.grey.shade100,
                      fgColor: Colors.black87,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  RoutineService.formatDaysSummary(item.days),
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Switch(
                value: item.isReminderActive,
                onChanged: (val) => _toggleReminder(item, val),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz, color: Colors.grey),
                onSelected: (action) {
                  if (action == 'edit') _openForm(existing: item);
                  if (action == 'delete') _confirmDelete(item);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Hapus', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniBadge({
    required IconData icon,
    required String text,
    required Color bgColor,
    required Color fgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fgColor),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoutineFormResult {
  final String title;
  final String category;
  final List<String> days;
  final String time;
  final bool isReminderActive;

  const _RoutineFormResult({
    required this.title,
    required this.category,
    required this.days,
    required this.time,
    required this.isReminderActive,
  });
}

class _RoutineFormSheet extends StatefulWidget {
  final RoutineItem? existing;
  const _RoutineFormSheet({this.existing});

  @override
  State<_RoutineFormSheet> createState() => _RoutineFormSheetState();
}

class _RoutineFormSheetState extends State<_RoutineFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late String _category;
  late TimeOfDay _time;
  late Set<String> _selectedDays;
  late bool _isReminderActive;
  String? _dayError;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _category = e?.category ?? 'Routine';
    _selectedDays = e != null
        ? Set<String>.from(e.days)
        : Set<String>.from(RoutineService.daysList);
    _isReminderActive = e?.isReminderActive ?? true;

    if (e != null && e.time.contains(':')) {
      final parts = e.time.split(':');
      final h = int.tryParse(parts[0]) ?? 7;
      final m = int.tryParse(parts[1]) ?? 0;
      _time = TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
    } else {
      _time = TimeOfDay.now();
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  String _formatTime(TimeOfDay t) {
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked != null && mounted) {
      setState(() => _time = picked);
    }
  }

  void _submit() {
    final isValidForm = _formKey.currentState!.validate();
    if (_selectedDays.isEmpty) {
      setState(() => _dayError = 'Pilih minimal 1 hari.');
      return;
    }
    if (!isValidForm) return;

    final orderedDays = RoutineService.daysList
        .where((day) => _selectedDays.contains(day))
        .toList();

    Navigator.pop(
      context,
      _RoutineFormResult(
        title: _titleCtrl.text.trim(),
        category: _category,
        days: orderedDays,
        time: _formatTime(_time),
        isReminderActive: _isReminderActive,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final periodLabel = RoutineItem.periodLabelFromHour(_time.hour);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.existing == null
                    ? 'Tambah Routine & Alarm'
                    : 'Edit Routine & Alarm',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF4A2535),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleCtrl,
                validator: RoutineService.validateTitle,
                decoration: InputDecoration(
                  labelText: 'Nama Rutinitas',
                  hintText: 'Contoh: Reapply Sunscreen / Retinol',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Kategori',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: RoutineService.categoriesList.map((cat) {
                  return ChoiceChip(
                    label: Text(cat),
                    selected: _category == cat,
                    onSelected: (_) => setState(() => _category = cat),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: Color(0xFFF3D1DC)),
                ),
                leading: const Icon(
                  Icons.access_time,
                  color: Color(0xFFE06388),
                ),
                title: const Text('Jam Pengingat'),
                subtitle: Text(
                  'Ketuk untuk atur jam bebas • $periodLabel',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: Text(
                  _formatTime(_time),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFE06388),
                  ),
                ),
                onTap: _pickTime,
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Pilih Hari',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  Wrap(
                    spacing: 6,
                    children: [
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _selectedDays =
                                Set<String>.from(RoutineService.daysList);
                            _dayError = null;
                          });
                        },
                        child: const Text('Setiap Hari'),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _selectedDays = {'Monday', 'Wednesday', 'Friday'};
                            _dayError = null;
                          });
                        },
                        child: const Text('Sen-Rab-Jum'),
                      ),
                    ],
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: RoutineService.daysList.map((day) {
                  final isSelected = _selectedDays.contains(day);
                  return FilterChip(
                    label: Text(RoutineService.dayShortLabel(day)),
                    selected: isSelected,
                    onSelected: (checked) {
                      setState(() {
                        if (checked) {
                          _selectedDays.add(day);
                        } else {
                          _selectedDays.remove(day);
                        }
                        _dayError = null;
                      });
                    },
                  );
                }).toList(),
              ),
              if (_dayError != null) ...[
                const SizedBox(height: 4),
                Text(
                  _dayError!,
                  style: const TextStyle(fontSize: 12, color: Colors.red),
                ),
              ],
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Aktifkan Notifikasi'),
                subtitle: Text(
                  'Ingatkan setiap ${_formatTime(_time)} ($periodLabel)',
                  style: const TextStyle(fontSize: 12),
                ),
                value: _isReminderActive,
                onChanged: (val) => setState(() => _isReminderActive = val),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _submit,
                child: Text(
                  widget.existing == null
                      ? 'Simpan Rutinitas'
                      : 'Simpan Perubahan',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}