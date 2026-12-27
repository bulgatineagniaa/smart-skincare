import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import '../models/routine_models.dart';
import '../models/uv_weather_model.dart';
import '../services/auth_service.dart';
import '../services/avatar_service.dart';
import '../services/notification_service.dart';
import '../services/routine_service.dart';
import '../services/uv_weather_service.dart';
import 'auth_screens.dart';
import 'feature_screens.dart';
import 'schedule_reminder_screens.dart';

class MainNavigation extends StatefulWidget {
  final String skinType;
  final int confidence;

  const MainNavigation({
    super.key,
    required this.skinType,
    required this.confidence,
  });

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  final AuthService _authService = AuthService();
  final AvatarService _avatarService = AvatarService();
  final RoutineService _routineService = RoutineService();
  final UvWeatherService _uvWeatherService = UvWeatherService();
  final ImagePicker _imagePicker = ImagePicker();
  int _selectedIndex = 0;
  late String _currentSkinType;
  String _userName = 'User';
  String? _avatarUrl;
  bool _isUploadingAvatar = false;
  bool _isScanningOcr = false;

  UvWeatherInfo? _uvWeather;
  bool _isLoadingUv = true;
  bool _uvLoadFailed = false;

  List<RoutineItem> _routines = [];
  bool _isLoadingRoutines = true;
  bool _routineLoadFailed = false;
  final Set<String> _togglingRoutineKeys = {};

  @override
  void initState() {
    super.initState();
    _currentSkinType = widget.skinType;
    NotificationService.instance.revision.addListener(_onRoutineRevision);
    _loadActiveUser();
    _initNotifications();
    _loadUvWeather();
  }

  @override
  void dispose() {
    NotificationService.instance.revision.removeListener(_onRoutineRevision);
    NotificationService.instance.stopInAppWatcher();
    super.dispose();
  }

  void _onRoutineRevision() {
    _refreshRoutineProgress();
  }

  Future<void> _initNotifications() async {
    NotificationService.instance.startInAppWatcher(_showInAppReminderDialog);
    await _refreshRoutineProgress();
  }

  Future<void> _loadUvWeather({bool showErrorSnackBar = false}) async {
    if (mounted) {
      setState(() {
        _isLoadingUv = true;
        _uvLoadFailed = false;
      });
    }

    try {
      final info = await _uvWeatherService.fetchTodayUv();
      if (!mounted) return;
      setState(() {
        _uvWeather = info;
        _isLoadingUv = false;
        _uvLoadFailed = false;
      });
    } catch (e) {
      debugPrint('UV Weather error: $e');
      if (!mounted) return;
      setState(() {
        _isLoadingUv = false;
        _uvLoadFailed = true;
      });
      if (showErrorSnackBar) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat cuaca: $e')),
        );
      }
    }
  }

  Future<void> _refreshRoutineProgress({bool showLoading = false}) async {
    if (showLoading && mounted) {
      setState(() {
        _isLoadingRoutines = true;
        _routineLoadFailed = false;
      });
    }

    try {
      final items = await _routineService.getRoutines();
      await NotificationService.instance.syncRoutines(items);
      if (!mounted) return;
      setState(() {
        _routines = items;
        _isLoadingRoutines = false;
        _routineLoadFailed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingRoutines = false;
        _routineLoadFailed = true;
      });
    }
  }

  Future<void> _toggleRoutineDone(RoutineItem item) async {
    final key = '${item.title}|${item.category}|${item.time}';
    if (_togglingRoutineKeys.contains(key)) return;

    setState(() => _togglingRoutineKeys.add(key));
    try {
      final updated = await _routineService.updateRoutine(
        item.copyWith(isDone: !item.isDone),
      );
      await NotificationService.instance.syncRoutines(updated);
      if (mounted) {
        setState(() {
          _routines = updated;
          _routineLoadFailed = false;
        });
      }
      NotificationService.instance.revision.value++;
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui status rutinitas: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _togglingRoutineKeys.remove(key));
      }
    }
  }

  IconData _routineReminderIcon(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('mask')) return Icons.spa_rounded;
    if (lower.contains('clean') ||
        lower.contains('wash') ||
        lower.contains('sabun')) {
      return Icons.bubble_chart_rounded;
    }
    if (lower.contains('sun') ||
        lower.contains('spf') ||
        lower.contains('pagi')) {
      return Icons.wb_sunny_rounded;
    }
    if (lower.contains('night') || lower.contains('malam')) {
      return Icons.nightlight_round;
    }
    if (lower.contains('serum') ||
        lower.contains('toner') ||
        lower.contains('essence')) {
      return Icons.water_drop_rounded;
    }
    if (lower.contains('moist') ||
        lower.contains('cream') ||
        lower.contains('pelembap')) {
      return Icons.auto_awesome_rounded;
    }
    return Icons.notifications_active_rounded;
  }

  void _showInAppReminderDialog(RoutineItem item) {
    if (!mounted) return;
    final categoryIcon = _routineReminderIcon(item.category);
    final badgeText = NotificationService.instance.buildCuteBadge(item.category);
    final titleText = NotificationService.instance.buildCuteTitle(item);
    final cuteMessage =
        NotificationService.instance.buildCuteMessage(item.category);

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup pengingat skincare',
      barrierColor: const Color(0x664A2535),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 330),
            child: SingleChildScrollView(
              clipBehavior: Clip.none,
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  // Kartu utama
                  Container(
                    margin: const EdgeInsets.only(top: 38),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: const Color(0xFFF3D1DC),
                        width: 1.4,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x2B4A2535),
                          blurRadius: 28,
                          offset: Offset(0, 12),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28.5),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Header gradasi sakura pink + hiasan kecil
                          Container(
                            width: double.infinity,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(0xFFFFF0F5), Color(0xFFFCE4EC)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: Stack(
                              children: [
                                Positioned(
                                  top: 18,
                                  left: 24,
                                  child: Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 16,
                                    color: const Color(0xFFE06388)
                                        .withValues(alpha: 0.35),
                                  ),
                                ),
                                Positioned(
                                  top: 34,
                                  left: 48,
                                  child: Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE06388)
                                          .withValues(alpha: 0.22),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 26,
                                  right: 54,
                                  child: Icon(
                                    Icons.favorite_rounded,
                                    size: 13,
                                    color: const Color(0xFFE06388)
                                        .withValues(alpha: 0.28),
                                  ),
                                ),
                                Positioned(
                                  top: 6,
                                  right: 6,
                                  child: IconButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogContext),
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 20,
                                    ),
                                    color: const Color(0xFF9C6B7E),
                                    visualDensity: VisualDensity.compact,
                                    splashRadius: 18,
                                  ),
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(20, 48, 20, 18),
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: Column(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 11,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.92),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            border: Border.all(
                                              color: const Color(0xFFF3D1DC),
                                            ),
                                          ),
                                          child: Text(
                                            badgeText,
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 0.6,
                                              color: Color(0xFFE06388),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          titleText,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 21,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF4A2535),
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          cuteMessage,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: Color(0xFF7B5263),
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Detail rutinitas + tombol aksi
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
                            child: Column(
                              children: [
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFFAFC),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: const Color(0xFFF3D1DC),
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        item.title,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF4A2535),
                                        ),
                                      ),
                                      if (item.category.trim().isNotEmpty ||
                                          item.time.trim().isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        Wrap(
                                          alignment: WrapAlignment.center,
                                          spacing: 8,
                                          runSpacing: 6,
                                          children: [
                                            if (item.category.trim().isNotEmpty)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      const Color(0xFFFCE4EC),
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      categoryIcon,
                                                      size: 13,
                                                      color: const Color(
                                                        0xFFE06388,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 5),
                                                    Text(
                                                      item.category,
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color:
                                                            Color(0xFFE06388),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            if (item.time.trim().isNotEmpty)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                  border: Border.all(
                                                    color:
                                                        const Color(0xFFF3D1DC),
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    const Icon(
                                                      Icons.schedule_rounded,
                                                      size: 13,
                                                      color: Color(0xFF4A2535),
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      item.time,
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color:
                                                            Color(0xFF4A2535),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  onPressed: () async {
                                    Navigator.pop(dialogContext);
                                    try {
                                      final updated =
                                          await _routineService.updateRoutine(
                                        item.copyWith(isDone: true),
                                      );
                                      await NotificationService.instance
                                          .syncRoutines(updated);
                                      if (!mounted) return;
                                      setState(() {
                                        _routines = updated;
                                        _routineLoadFailed = false;
                                      });
                                      NotificationService
                                          .instance.revision.value++;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          behavior: SnackBarBehavior.floating,
                                          backgroundColor:
                                              const Color(0xFF4A2535),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(16),
                                          ),
                                          content: Row(
                                            children: [
                                              const Icon(
                                                Icons.favorite_rounded,
                                                color: Color(0xFFF8BBD0),
                                                size: 18,
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(
                                                  'Yeay! "${item.title}" beres, makin glowing deh 🌸',
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    } catch (e) {
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Gagal menandai selesai: $e',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFE06388),
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    minimumSize:
                                        const Size(double.infinity, 48),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.favorite_rounded,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'Udah Pakai!',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextButton(
                                  onPressed: () => Navigator.pop(dialogContext),
                                  style: TextButton.styleFrom(
                                    foregroundColor: const Color(0xFF9C6B7E),
                                    minimumSize:
                                        const Size(double.infinity, 38),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                  ),
                                  child: const Text(
                                    'Nanti Dulu',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Ikon stiker mengambang di atas kartu
                  Positioned(
                    top: 0,
                    child: SizedBox(
                      width: 76,
                      height: 76,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFF3D1DC),
                                width: 2.2,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x30E06388),
                                  blurRadius: 18,
                                  offset: Offset(0, 6),
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.all(6),
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFFFFF0F5),
                                    Color(0xFFFCE4EC),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                categoryIcon,
                                color: const Color(0xFFE06388),
                                size: 34,
                              ),
                            ),
                          ),
                          Positioned(
                            left: -3,
                            top: 4,
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFF9BB8),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.favorite_rounded,
                                color: Colors.white,
                                size: 11,
                              ),
                            ),
                          ),
                          Positioned(
                            right: -3,
                            bottom: 2,
                            child: Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE06388),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2.2,
                                ),
                              ),
                              child: const Icon(
                                Icons.auto_awesome_rounded,
                                color: Colors.white,
                                size: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeIn,
        );
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.85, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  Future<void> _loadActiveUser() async {
    final user = await _authService.getCurrentUser();
    if (user != null && mounted) {
      setState(() {
        if (user.name.isNotEmpty) {
          _userName = user.name;
        }
        if (user.skinType.isNotEmpty) {
          _currentSkinType = user.skinType;
        }
      });
    }

    try {
      final url = await _avatarService.getAvatarUrl();
      if (mounted) {
        setState(() => _avatarUrl = url);
      }
    } catch (_) {
      // Kolom avatar_url mungkin belum ditambahkan di tabel profiles
    }
  }

  Future<void> _changeAvatar(ImageSource source) async {
    if (_isUploadingAvatar) return;
    setState(() => _isUploadingAvatar = true);
    try {
      final newUrl = await _avatarService.pickAndUploadAvatar(source);
      if (!mounted || newUrl == null) return;
      setState(() => _avatarUrl = newUrl);
      await _routineService.addHistory(
        title: 'Ubah Foto Profil',
        note: 'Foto profil diperbarui',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto profil berhasil diperbarui!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengubah foto profil: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isUploadingAvatar = false);
      }
    }
  }

  Future<void> _removeAvatar() async {
    if (_isUploadingAvatar) return;
    setState(() => _isUploadingAvatar = true);
    try {
      await _avatarService.removeAvatar();
      if (!mounted) return;
      setState(() => _avatarUrl = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto profil berhasil dihapus.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus foto profil: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isUploadingAvatar = false);
      }
    }
  }

  Future<void> _updateSkinType(String val) async {
    setState(() => _currentSkinType = val);
    try {
      await _authService.updateProfile(skinType: val);
      await _routineService.addHistory(
        title: 'Ubah Jenis Kulit: $val',
        note: 'Diubah dari halaman Profile',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui jenis kulit: $e')),
      );
    }
  }

  Future<void> _updateUserName(String val) async {
    setState(() => _userName = val);
    try {
      await _authService.updateProfile(name: val);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui nama profil: $e')),
      );
    }
  }

  Future<void> _handleLogout() async {
    await NotificationService.instance.clearAll();
    _avatarUrl = null;
    await _authService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  String _skinImagePath(String type) {
    final lower = type.toLowerCase();
    if (lower.contains('oily') || lower.contains('berminyak')) {
      return 'assets/images/skin_oily.jpg';
    } else if (lower.contains('dry') || lower.contains('kering')) {
      return 'assets/images/skin_dry.jpg';
    } else if (lower.contains('combination') || lower.contains('kombinasi')) {
      return 'assets/images/skin_combination.jpg';
    } else if (lower.contains('sensitive') || lower.contains('sensitif')) {
      return 'assets/images/skin_sensitive.jpg';
    } else if (lower.contains('acne') || lower.contains('jerawat')) {
      return 'assets/images/skin_acne.jpg';
    }
    return 'assets/images/skin_normal.jpg';
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomeScreen(),
      _buildScanScreen(),
      const RoutineTabScreen(),
      ProfileTabScreen(
        userName: _userName,
        skinType: _currentSkinType,
        avatarUrl: _avatarUrl,
        isUploadingAvatar: _isUploadingAvatar,
        onPickAvatarFromGallery: () => _changeAvatar(ImageSource.gallery),
        onPickAvatarFromCamera: () => _changeAvatar(ImageSource.camera),
        onRemoveAvatar: _removeAvatar,
        onSkinTypeChanged: _updateSkinType,
        onNameChanged: _updateUserName,
        onOpenReminder: () => setState(() => _selectedIndex = 2),
        onLogout: _handleLogout,
      ),
    ];

    return Scaffold(
      body: SafeArea(child: pages[_selectedIndex]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFFE06388),
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() => _selectedIndex = index);
          if (index == 0) {
            _refreshRoutineProgress();
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.camera_alt_outlined),
            label: 'Scan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.alarm_on_outlined),
            label: 'Routine',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildHomeScreen() {
    final todayName = RoutineService.dayNameFromWeekday(DateTime.now().weekday);
    final todayShort = RoutineService.dayShortLabel(todayName);
    final todayRoutines = _routines
        .where((item) => item.days.contains(todayName))
        .toList()
      ..sort((a, b) => a.time.compareTo(b.time));

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hi, $_userName! 🌸',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4A2535),
                    ),
                  ),
                  const Text(
                    'Your skin deserves the best care ✨',
                    style: TextStyle(color: Colors.black54, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () => setState(() => _selectedIndex = 3),
              child: ProfileAvatar(avatarUrl: _avatarUrl, radius: 22),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _buildTodaySkinCard(todayShort, todayRoutines),
        const SizedBox(height: 16),
        _buildUvWeatherCard(),
        const SizedBox(height: 16),
        _buildMixCheckerBanner(),
        const SizedBox(height: 22),
        _buildTodayRoutineSection(todayRoutines),
      ],
    );
  }

  Widget _buildTodaySkinCard(
    String todayShort,
    List<RoutineItem> todayRoutines,
  ) {
    final totalToday = todayRoutines.length;
    final doneToday = todayRoutines.where((item) => item.isDone).length;
    final progress =
        totalToday == 0 ? 0.0 : (doneToday / totalToday).clamp(0.0, 1.0);
    final isAllDone = totalToday > 0 && doneToday == totalToday;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF3D1DC)),
        ),
        child: InkWell(
          onTap: () {
            if (_routineLoadFailed) {
              _refreshRoutineProgress(showLoading: true);
            } else {
              setState(() => _selectedIndex = 2);
            }
          },
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Today's Skin",
                      style: TextStyle(color: Colors.black54, fontSize: 13),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFCE4EC),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Hari ini • $todayShort',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFE06388),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFCE4EC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFF3D1DC)),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: Image.asset(
                          _skinImagePath(_currentSkinType),
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return const Center(
                              child: Icon(
                                Icons.favorite,
                                color: Color(0xFFE97499),
                                size: 26,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _currentSkinType,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF4A2535),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isLoadingRoutines
                                ? 'Memuat progres...'
                                : _routineLoadFailed
                                    ? 'Gagal memuat progres'
                                    : totalToday == 0
                                        ? 'Belum ada jadwal hari ini'
                                        : isAllDone
                                            ? 'Semua jadwal selesai! ✨'
                                            : '$doneToday dari $totalToday rutinitas selesai',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: _routineLoadFailed
                                  ? Colors.redAccent
                                  : isAllDone
                                      ? Colors.green
                                      : Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFFE06388),
                      size: 22,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                LinearProgressIndicator(
                  value: _isLoadingRoutines
                      ? null
                      : _routineLoadFailed
                          ? 0.0
                          : progress,
                  backgroundColor: const Color(0xFFFCE4EC),
                  color: isAllDone ? Colors.green : const Color(0xFFE97499),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(10),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUvWeatherCard() {
    final uv = _uvWeather;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3D1DC)),
      ),
      child: _isLoadingUv
          ? const Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Color(0xFFE06388),
                  ),
                ),
                SizedBox(width: 12),
                Text(
                  'Memuat info cuaca & UV hari ini...',
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
              ],
            )
          : (_uvLoadFailed || uv == null)
              ? Row(
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      color: Colors.black45,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Info cuaca & UV belum tersedia.',
                        style: TextStyle(fontSize: 13, color: Colors.black54),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          _loadUvWeather(showErrorSnackBar: true),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFE06388),
                      ),
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.wb_sunny_rounded,
                          color: Color(0xFFE06388),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Cuaca & UV Hari Ini',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF4A2535),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: uv.uvIndexMax >= 6
                                ? const Color(0xFFFFEBEE)
                                : const Color(0xFFFCE4EC),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            uv.uvLevel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: uv.uvIndexMax >= 6
                                  ? Colors.redAccent
                                  : const Color(0xFFE06388),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () =>
                              _loadUvWeather(showErrorSnackBar: true),
                          icon: const Icon(
                            Icons.refresh_rounded,
                            size: 18,
                            color: Color(0xFF9C6B7E),
                          ),
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.only(left: 4),
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        _uvMetricChip(
                          Icons.wb_twilight_rounded,
                          'UV Max ${uv.uvIndexMax.toStringAsFixed(1)}',
                        ),
                        _uvMetricChip(
                          Icons.thermostat_rounded,
                          '${uv.temperatureC.toStringAsFixed(0)}°C',
                        ),
                        _uvMetricChip(
                          Icons.water_drop_outlined,
                          'Lembap ${uv.humidity.toStringAsFixed(0)}%',
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF0F5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        uv.skincareAdvice,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF4A2535),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _uvMetricChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF3D1DC)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: const Color(0xFFE06388)),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF4A2535),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMixCheckerBanner() {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFF0F5), Color(0xFFFCE4EC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF3D1DC)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14E06388),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MixCheckerScreen(skinType: _currentSkinType),
              ),
            );
          },
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.science_outlined,
                    color: Color(0xFFE06388),
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mix Checker',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4A2535),
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Cek kecocokan 2 bahan aktif sebelum dipakai bersamaan',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.black54,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: Color(0xFFE06388),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTodayRoutineSection(List<RoutineItem> todayRoutines) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Jadwal Hari Ini',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF4A2535),
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _selectedIndex = 2),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFE06388),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Lihat Semua',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_isLoadingRoutines)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFF3D1DC)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Color(0xFFE06388),
                  ),
                ),
                SizedBox(width: 12),
                Text(
                  'Memuat jadwal hari ini...',
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
              ],
            ),
          )
        else if (_routineLoadFailed)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFF3D1DC)),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  color: Colors.redAccent,
                  size: 32,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Gagal memuat rutinitas hari ini.',
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => _refreshRoutineProgress(showLoading: true),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Coba Lagi'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFE06388),
                    side: const BorderSide(color: Color(0xFFF3D1DC)),
                    minimumSize: const Size(0, 38),
                  ),
                ),
              ],
            ),
          )
        else if (todayRoutines.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFF3D1DC)),
            ),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 26,
                  backgroundColor: Color(0xFFFCE4EC),
                  child: Icon(
                    Icons.event_available_outlined,
                    color: Color(0xFFE06388),
                    size: 26,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Belum ada jadwal hari ini',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                    color: Color(0xFF4A2535),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tambahkan rutinitas pagi atau malammu biar lebih konsisten.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: Colors.black54),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () => setState(() => _selectedIndex = 2),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFE06388),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Tambah Jadwal'),
                ),
              ],
            ),
          )
        else
          for (int i = 0; i < todayRoutines.length; i++) ...[
            _buildRoutineCheckCard(todayRoutines[i]),
            if (i < todayRoutines.length - 1) const SizedBox(height: 10),
          ],
      ],
    );
  }

  Widget _buildRoutineCheckCard(RoutineItem item) {
    final key = '${item.title}|${item.category}|${item.time}';
    final isToggling = _togglingRoutineKeys.contains(key);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        decoration: BoxDecoration(
          color: item.isDone ? const Color(0xFFF7FCF7) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: item.isDone
                ? const Color(0xFFC8E6C9)
                : const Color(0xFFF3D1DC),
          ),
        ),
        child: InkWell(
          onTap: isToggling ? null : () => _toggleRoutineDone(item),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: item.isDone ? Colors.green : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: item.isDone
                          ? Colors.green
                          : const Color(0xFFE06388),
                      width: 2,
                    ),
                  ),
                  child: isToggling
                      ? Padding(
                          padding: const EdgeInsets.all(5),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: item.isDone
                                ? Colors.white
                                : const Color(0xFFE06388),
                          ),
                        )
                      : item.isDone
                          ? const Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: Colors.white,
                            )
                          : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: item.isDone
                              ? Colors.black45
                              : const Color(0xFF4A2535),
                          decoration:
                              item.isDone ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: item.isDone
                                  ? const Color(0xFFE8F5E9)
                                  : const Color(0xFFFCE4EC),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item.category,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: item.isDone
                                    ? Colors.green.shade700
                                    : const Color(0xFFE06388),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.schedule_rounded,
                            size: 13,
                            color: Colors.black45,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            item.time,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (item.isDone)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Selesai',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _extractIngredientsSection(String rawText) {
    final lines = rawText
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    if (lines.isEmpty) return '';

    // Prioritas 1: label di awal baris (toleran typo OCR seperti lngredients / Komposisl)
    final startLineRegex = RegExp(
      r'^(?:full\s+|all\s+|active\s+|key\s+|hero\s+)?'
      r'(?:ingredients?|ingrediens|lngredients|1ngredients|ingredlents|'
      r'komposis[il]|kandungan|bahan\s*aktif|bahan\s*-?\s*bahan|inci)\b'
      r'\s*[:;\-–—.]?\s*(.*)$',
      caseSensitive: false,
    );

    // Prioritas 2: label di tengah baris (wajib ada tanda titik dua/koma agar tidak salah tangkap kalimat promosi)
    final startInlineRegex = RegExp(
      r'(?:active\s+|key\s+|hero\s+)?'
      r'(?:ingredients?|ingrediens|lngredients|1ngredients|ingredlents|'
      r'komposis[il]|kandungan|bahan\s*aktif|inci)\s*[:;]\s*(.*)$',
      caseSensitive: false,
    );

    final marketingTailRegex = RegExp(
      r'^(?:that|for|to|which|yang|untuk|dapat|membantu|dengan)\b',
      caseSensitive: false,
    );

    int startIndex = -1;
    String firstLineTail = '';

    for (int i = 0; i < lines.length; i++) {
      final match = startLineRegex.firstMatch(lines[i]);
      if (match != null) {
        final tail = (match.group(1) ?? '').trim();
        if (tail.isNotEmpty && marketingTailRegex.hasMatch(tail)) {
          continue;
        }
        startIndex = i;
        firstLineTail = tail;
        break;
      }
    }

    if (startIndex == -1) {
      for (int i = 0; i < lines.length; i++) {
        final match = startInlineRegex.firstMatch(lines[i]);
        if (match != null) {
          startIndex = i;
          firstLineTail = (match.group(1) ?? '').trim();
          break;
        }
      }
    }

    // Jika label tidak terdeteksi (mis. foto bagian depan botol), kembalikan teks bersih agar tetap bisa diedit manual
    if (startIndex == -1) {
      return lines.join('\n');
    }

    // Penanda akhir daftar ingredients di kemasan
    final stopRegex = RegExp(
      r'\b(?:cara\s*(?:pakai|penggunaan|penyimpanan)|aturan\s*pakai|'
      r'petunjuk\s*(?:penggunaan|pemakaian)|how\s*to\s*use|directions?|'
      r'usage|peringatan|perhatian|warnings?|caution|'
      r'diproduksi(?:\s*oleh)?|didistribusikan(?:\s*oleh)?|'
      r'diimpor(?:\s*oleh)?|manufactured(?:\s*by)?|distributed(?:\s*by)?|'
      r'imported(?:\s*by)?|made\s*in|penyimpanan|simpan\s*di|storage|'
      r'netto|net\s*wt|isi\s*bersih|expired|expiry|exp\s*date|'
      r'(?:no\.?\s*)?bpom|(?:no\.?\s*)?pom\s*na\d*|(?:no\.?\s*)?halal|'
      r'(?:no\.?\s*)?batch|lppom|mfg|kode\s*produksi|barcode|'
      r'dermatologically\s*tested|customer\s*care|layanan\s*konsumen|'
      r'hubungi|khasiat|manfaat|kegunaan|benefits?|disclaimer|'
      r'na\d{8,})\b|www\.|https?://|@',
      caseSensitive: false,
    );

    final collected = <String>[];

    bool appendLine(String line) {
      final stopMatch = stopRegex.firstMatch(line);
      if (stopMatch != null) {
        final beforeStop = line.substring(0, stopMatch.start).trim();
        if (beforeStop.isNotEmpty) {
          collected.add(beforeStop);
        }
        return true;
      }
      if (line.isNotEmpty) {
        collected.add(line);
      }
      return false;
    }

    if (firstLineTail.isNotEmpty) {
      final shouldStop = appendLine(firstLineTail);
      if (!shouldStop) {
        for (int i = startIndex + 1; i < lines.length; i++) {
          if (appendLine(lines[i])) break;
        }
      }
    } else {
      for (int i = startIndex + 1; i < lines.length; i++) {
        if (appendLine(lines[i])) break;
      }
    }

    if (collected.isEmpty) {
      return lines.join('\n');
    }

    return collected
        .join(' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'-\s+'), '-')
        .replaceAll(RegExp(r'\s+,'), ',')
        .replaceAll(RegExp(r'\s+\.'), '.')
        .replaceFirst(RegExp(r'^[:;\-–—.\s]+'), '')
        .replaceAll(RegExp(r'[,;:\-\s.]+$'), '')
        .trim();
  }

  Future<void> _scanIngredients(ImageSource source) async {
    if (_isScanningOcr) return;
    setState(() => _isScanningOcr = true);
    bool dialogShown = false;

    try {
      final pickedFile = await _imagePicker.pickImage(source: source);
      if (pickedFile == null) return;

      if (!mounted) return;
      dialogShown = true;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                CircularProgressIndicator(color: Color(0xFFE06388)),
                SizedBox(width: 16),
                Expanded(
                  child: Text('Membaca teks kandungan dari foto...'),
                ),
              ],
            ),
          ),
        ),
      );

      final textRecognizer = TextRecognizer(
        script: TextRecognitionScript.latin,
      );
      String cleanedText = '';
      try {
        final inputImage = InputImage.fromFilePath(pickedFile.path);
        final recognizedText = await textRecognizer.processImage(inputImage);
        cleanedText = _extractIngredientsSection(recognizedText.text);
      } finally {
        await textRecognizer.close();
      }

      if (dialogShown && mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        dialogShown = false;
      }

      if (!mounted) return;

      if (cleanedText.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Teks tidak terbaca. Coba foto lebih dekat dengan cahaya yang cukup.',
            ),
          ),
        );
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => KetikKandunganScreen(
            skinType: _currentSkinType,
            initialText: cleanedText,
          ),
        ),
      );
    } catch (e) {
      if (dialogShown && mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        dialogShown = false;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memproses gambar: $e')),
      );
    } finally {
      if (dialogShown && mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      if (mounted) {
        setState(() => _isScanningOcr = false);
      }
    }
  }

  Widget _buildScanScreen() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Cek Kandungan Produkmu',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Color(0xFF4A2535),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Pilih cara untuk memulai',
          style: TextStyle(color: Colors.black54, fontSize: 14),
        ),
        const SizedBox(height: 20),
        _scanOptionCard(
          icon: Icons.camera_alt_outlined,
          title: 'Scan Produk',
          subtitle: 'Gunakan kamera untuk scan ingredients',
          onTap: () => _scanIngredients(ImageSource.camera),
        ),
        _scanOptionCard(
          icon: Icons.photo_library_outlined,
          title: 'Ambil dari Galeri',
          subtitle: 'Upload foto kemasan atau ingredients',
          onTap: () => _scanIngredients(ImageSource.gallery),
        ),
        _scanOptionCard(
          icon: Icons.edit_outlined,
          title: 'Ketik Kandungan',
          subtitle: 'Ketik ingredients secara manual',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    KetikKandunganScreen(skinType: _currentSkinType),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFCE4EC),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '💡 Tips',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF4A2535),
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Pastikan foto ingredients terlihat jelas agar hasil analisis lebih akurat.',
                style: TextStyle(fontSize: 13, color: Colors.black87),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _scanOptionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFF3D1DC)),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFFCE4EC),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: const Color(0xFFE06388)),
          ),
          title:
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
          onTap: onTap,
        ),
      ),
    );
  }
}