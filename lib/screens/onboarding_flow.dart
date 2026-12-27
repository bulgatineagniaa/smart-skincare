import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/routine_service.dart';
import 'auth_screens.dart';
import 'main_navigation.dart';

/// State bahasa sederhana yang dipakai bersama di alur onboarding.
/// true = Bahasa Indonesia, false = Bahasa Inggris.
class AppLanguage {
  static final ValueNotifier<bool> isIndonesian = ValueNotifier<bool>(true);

  static void toggle() {
    isIndonesian.value = !isIndonesian.value;
  }
}

class _LanguageToggleButton extends StatelessWidget {
  const _LanguageToggleButton();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppLanguage.isIndonesian,
      builder: (context, isId, _) {
        return InkWell(
          onTap: AppLanguage.toggle,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFCE4EC),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFF3D1DC), width: 1.2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.language_rounded,
                  size: 16,
                  color: Color(0xFFE06388),
                ),
                const SizedBox(width: 6),
                Text(
                  isId ? 'ID' : 'EN',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4A2535),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppLanguage.isIndonesian,
      builder: (context, isId, _) {
        return Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Align(
                    alignment: Alignment.centerRight,
                    child: _LanguageToggleButton(),
                  ),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 280),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(24),
                                child: Image.asset(
                                  'assets/images/onboarding_hero.jpg',
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      width: 140,
                                      height: 140,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFFCE4EC),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.spa_rounded,
                                        size: 72,
                                        color: Color(0xFFE06388),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 28),
                            const Text(
                              'SmartSkincare',
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF4A2535),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              isId
                                  ? 'Kenali Kulitmu Lebih Baik'
                                  : 'Know Your Skin Better',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFE06388),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              isId
                                  ? 'Kenali jenis kulitmu, cek kandungan produk, atur jadwal rutin, dan simpan progres perawatanmu secara aman.'
                                  : 'Know your skin type, analyze product ingredients, schedule routines, and save your skincare progress safely.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 15,
                                color: Colors.black54,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      );
                    },
                    child: Text(isId ? 'Mulai Sekarang' : 'Get Started'),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SkinTypeOption {
  final String label;
  final String labelId;
  final String labelEn;
  final String subtitleId;
  final String subtitleEn;
  final String imagePath;
  final IconData icon;
  final int confidence;

  const _SkinTypeOption({
    required this.label,
    required this.labelId,
    required this.labelEn,
    required this.subtitleId,
    required this.subtitleEn,
    required this.imagePath,
    required this.icon,
    required this.confidence,
  });
}

String _skinImagePath(String type) {
  switch (type) {
    case 'Oily Skin':
      return 'assets/images/skin_oily.jpg';
    case 'Dry Skin':
      return 'assets/images/skin_dry.jpg';
    case 'Combination Skin':
      return 'assets/images/skin_combination.jpg';
    case 'Sensitive Skin':
      return 'assets/images/skin_sensitive.jpg';
    case 'Acne Skin':
      return 'assets/images/skin_acne.jpg';
    default:
      return 'assets/images/skin_normal.jpg';
  }
}

String _localizedSkinType(String type, bool isId) {
  if (!isId) return type;
  switch (type) {
    case 'Oily Skin':
      return 'Kulit Berminyak';
    case 'Dry Skin':
      return 'Kulit Kering';
    case 'Combination Skin':
      return 'Kulit Kombinasi';
    case 'Sensitive Skin':
      return 'Kulit Sensitif';
    case 'Acne Skin':
      return 'Kulit Berjerawat';
    default:
      return 'Kulit Normal';
  }
}

class ChooseSkinTypeScreen extends StatefulWidget {
  const ChooseSkinTypeScreen({super.key});

  @override
  State<ChooseSkinTypeScreen> createState() => _ChooseSkinTypeScreenState();
}

class _ChooseSkinTypeScreenState extends State<ChooseSkinTypeScreen> {
  static const _skinTypes = [
    _SkinTypeOption(
      label: 'Normal Skin',
      labelId: 'Normal',
      labelEn: 'Normal',
      subtitleId: 'Seimbang, tidak terlalu berminyak atau kering',
      subtitleEn: 'Balanced, neither too oily nor too dry',
      imagePath: 'assets/images/skin_normal.jpg',
      icon: Icons.sentiment_satisfied_alt,
      confidence: 92,
    ),
    _SkinTypeOption(
      label: 'Oily Skin',
      labelId: 'Berminyak',
      labelEn: 'Oily',
      subtitleId: 'Cenderung mengilap dengan sebum berlebih',
      subtitleEn: 'Tends to be shiny with excess sebum',
      imagePath: 'assets/images/skin_oily.jpg',
      icon: Icons.water_drop_outlined,
      confidence: 85,
    ),
    _SkinTypeOption(
      label: 'Dry Skin',
      labelId: 'Kering',
      labelEn: 'Dry',
      subtitleId: 'Terasa tertarik, kusam, atau mudah mengelupas',
      subtitleEn: 'Feels tight, dull, or easily flaky',
      imagePath: 'assets/images/skin_dry.jpg',
      icon: Icons.wb_sunny_outlined,
      confidence: 82,
    ),
    _SkinTypeOption(
      label: 'Combination Skin',
      labelId: 'Kombinasi',
      labelEn: 'Combination',
      subtitleId: 'Berminyak di T-zone dan kering di pipi',
      subtitleEn: 'Oily in the T-zone and dry on cheeks',
      imagePath: 'assets/images/skin_combination.jpg',
      icon: Icons.contrast,
      confidence: 87,
    ),
    _SkinTypeOption(
      label: 'Sensitive Skin',
      labelId: 'Sensitif',
      labelEn: 'Sensitive',
      subtitleId: 'Mudah kemerahan atau perih pada bahan keras',
      subtitleEn: 'Easily red or irritated by harsh ingredients',
      imagePath: 'assets/images/skin_sensitive.jpg',
      icon: Icons.shield_outlined,
      confidence: 80,
    ),
    _SkinTypeOption(
      label: 'Acne Skin',
      labelId: 'Berjerawat',
      labelEn: 'Acne',
      subtitleId: 'Rentan komedo, bruntusan, dan jerawat',
      subtitleEn: 'Prone to clogged pores and breakouts',
      imagePath: 'assets/images/skin_acne.jpg',
      icon: Icons.healing_outlined,
      confidence: 78,
    ),
  ];

  int _selectedIndex = 0;
  bool _isSaving = false;

  Future<void> _onContinue() async {
    final selected = _skinTypes[_selectedIndex];
    final skinLabel = selected.label;
    final confidence = selected.confidence;
    final isId = AppLanguage.isIndonesian.value;

    setState(() => _isSaving = true);
    try {
      await AuthService().updateProfile(
        skinType: skinLabel,
        confidence: confidence,
      );
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AnalysisResultScreen(
            skinType: skinLabel,
            confidence: confidence,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isId
                ? 'Gagal menyimpan jenis kulit: $e'
                : 'Failed to save skin type: $e',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppLanguage.isIndonesian,
      builder: (context, isId, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(isId ? 'Pilih Jenis Kulit' : 'Choose Your Skin Type'),
            actions: const [
              Padding(
                padding: EdgeInsets.only(right: 16),
                child: Center(child: _LanguageToggleButton()),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Text(
                    isId
                        ? 'Pilih kondisi kulit yang paling menggambarkan kulitmu saat ini:'
                        : 'Select the skin condition that best describes your skin right now:',
                    style: const TextStyle(fontSize: 14, color: Colors.black54),
                  ),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 4,
                    ),
                    itemCount: _skinTypes.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.78,
                    ),
                    itemBuilder: (context, index) {
                      final item = _skinTypes[index];
                      final isSelected = index == _selectedIndex;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedIndex = index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFFFCE4EC)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFFE06388)
                                  : const Color(0xFFF3D1DC),
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Stack(
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(10),
                                child: Column(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        width: double.infinity,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          child: Image.asset(
                                            item.imagePath,
                                            fit: BoxFit.contain,
                                            errorBuilder:
                                                (context, error, stackTrace) {
                                              return Center(
                                                child: CircleAvatar(
                                                  radius: 28,
                                                  backgroundColor:
                                                      const Color(0xFFFCE4EC),
                                                  child: Icon(
                                                    item.icon,
                                                    size: 30,
                                                    color:
                                                        const Color(0xFFE06388),
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      isId ? item.labelId : item.labelEn,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF4A2535),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      isId ? item.subtitleId : item.subtitleEn,
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.black54,
                                        height: 1.25,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isSelected)
                                const Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Icon(
                                    Icons.check_circle,
                                    color: Color(0xFFE06388),
                                    size: 22,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _onContinue,
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(isId ? 'Lanjutkan' : 'Continue'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class AnalysisResultScreen extends StatefulWidget {
  final String skinType;
  final int confidence;

  const AnalysisResultScreen({
    super.key,
    required this.skinType,
    required this.confidence,
  });

  @override
  State<AnalysisResultScreen> createState() => _AnalysisResultScreenState();
}

class _AnalysisResultScreenState extends State<AnalysisResultScreen> {
  bool _isSaving = false;

  String _focusTip(String type, bool isId) {
    if (isId) {
      switch (type) {
        case 'Oily Skin':
          return 'Fokus pada pembersih lembut, kontrol sebum (Niacinamide), dan pelembap ringan bertekstur gel.';
        case 'Dry Skin':
          return 'Fokus pada hidrasi mendalam dengan Hyaluronic Acid, Ceramide, dan pelembap bertekstur krim.';
        case 'Combination Skin':
          return 'Gunakan perawatan seimbang: kontrol minyak di area T-zone dan hidrasi cukup di area pipi.';
        case 'Sensitive Skin':
          return 'Hindari pewangi berlebih dan alkohol keras. Utamakan bahan penenang seperti Centella Asiatica.';
        case 'Acne Skin':
          return 'Fokus pada bahan anti-inflamasi, eksfoliasi lembut (Salicylic Acid), dan produk non-comedogenic.';
        default:
          return 'Pertahankan skin barrier dengan rutinitas basic: cleanser lembut, pelembap, dan sunscreen harian.';
      }
    }
    switch (type) {
      case 'Oily Skin':
        return 'Focus on gentle cleansing, sebum control (Niacinamide), and lightweight gel moisturizers.';
      case 'Dry Skin':
        return 'Focus on deep hydration with Hyaluronic Acid, Ceramide, and rich cream moisturizers.';
      case 'Combination Skin':
        return 'Keep care balanced: control oil in the T-zone and provide enough hydration on your cheeks.';
      case 'Sensitive Skin':
        return 'Avoid strong fragrances and harsh alcohols. Prioritize soothing ingredients like Centella Asiatica.';
      case 'Acne Skin':
        return 'Focus on anti-inflammatory ingredients, gentle exfoliation (Salicylic Acid), and non-comedogenic formulas.';
      default:
        return 'Maintain your skin barrier with a simple routine: gentle cleanser, moisturizer, and daily sunscreen.';
    }
  }

  Future<void> _goToHome() async {
    final isId = AppLanguage.isIndonesian.value;
    setState(() => _isSaving = true);
    try {
      await AuthService().updateProfile(
        skinType: widget.skinType,
        confidence: widget.confidence,
      );
      await RoutineService().addHistory(
        title: 'Analisis Kulit: ${widget.skinType}',
        note: isId
            ? 'Tersimpan dari pilihan jenis kulit'
            : 'Saved from skin type selection',
      );
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => MainNavigation(
            skinType: widget.skinType,
            confidence: widget.confidence,
          ),
        ),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isId
                ? 'Gagal menyimpan hasil analisis: $e'
                : 'Failed to save analysis result: $e',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppLanguage.isIndonesian,
      builder: (context, isId, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              isId ? 'Hasil Analisis Kulit' : 'Skin Analysis Result',
            ),
            actions: const [
              Padding(
                padding: EdgeInsets.only(right: 16),
                child: Center(child: _LanguageToggleButton()),
              ),
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border:
                                Border.all(color: const Color(0xFFF3D1DC)),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 112,
                                height: 112,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFCE4EC),
                                  borderRadius: BorderRadius.circular(22),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(22),
                                  child: Image.asset(
                                    _skinImagePath(widget.skinType),
                                    fit: BoxFit.contain,
                                    errorBuilder:
                                        (context, error, stackTrace) {
                                      return const Center(
                                        child: Icon(
                                          Icons.verified_rounded,
                                          size: 48,
                                          color: Color(0xFFE06388),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                isId ? 'Jenis Kulit Kamu' : 'Your Skin Type',
                                style: const TextStyle(
                                  color: Colors.black54,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _localizedSkinType(widget.skinType, isId),
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF4A2535),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _focusTip(widget.skinType, isId),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.black87,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _goToHome,
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(isId ? 'Masuk ke Beranda' : 'Go to Home'),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}