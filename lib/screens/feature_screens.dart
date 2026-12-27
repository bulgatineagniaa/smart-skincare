import 'package:flutter/material.dart';
import '../models/catalog_models.dart';
import '../models/routine_models.dart';
import '../services/auth_service.dart';
import '../services/catalog_service.dart';
import '../services/routine_service.dart';

// 1. HALAMAN KETIK KANDUNGAN MANUAL (MENYESUAIKAN SKIN TYPE AKUN)
class KetikKandunganScreen extends StatefulWidget {
  final String skinType;
  final String? initialText;

  const KetikKandunganScreen({
    super.key,
    this.skinType = 'Normal Skin',
    this.initialText,
  });

  @override
  State<KetikKandunganScreen> createState() => _KetikKandunganScreenState();
}

class _KetikKandunganScreenState extends State<KetikKandunganScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _controller = TextEditingController();
  final CatalogService _catalogService = CatalogService();

  List<IngredientInfo> _allIngredients = [];
  List<IngredientInfo> _matched = [];
  bool _isLoadingCatalog = true;
  String? _catalogError;
  bool _hasAnalyzed = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialText?.trim();
    if (initial != null && initial.isNotEmpty) {
      _controller.text = initial;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Hasil scan masuk. Silakan cek & rapikan teks sebelum dianalisis.',
            ),
          ),
        );
      });
    }
    _loadIngredients();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadIngredients() async {
    setState(() {
      _isLoadingCatalog = true;
      _catalogError = null;
    });

    try {
      final items = await _catalogService.getIngredients();
      if (!mounted) return;
      setState(() {
        _allIngredients = items;
        _isLoadingCatalog = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _catalogError = 'Gagal memuat katalog bahan: $e';
        _isLoadingCatalog = false;
      });
    }
  }

  Future<void> _analyzeText() async {
    if (!_formKey.currentState!.validate()) return;

    if (_allIngredients.isEmpty) {
      await _loadIngredients();
      if (_allIngredients.isEmpty || !mounted) return;
    }

    final input = _controller.text.toLowerCase();
    final found = _allIngredients.where((item) {
      return input.contains(item.name.toLowerCase());
    }).toList();

    setState(() {
      _matched = found;
      _hasAnalyzed = true;
    });

    await RoutineService().addHistory(
      title: 'Cek Kandungan Produk',
      note: '${found.length} bahan dikenali (${widget.skinType})',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ketik Kandungan')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFCE4EC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFF3D1DC)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.face_retouching_natural,
                  color: Color(0xFFE06388),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Analisis disesuaikan untuk: ${widget.skinType}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4A2535),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Masukkan daftar kandungan (ingredients) yang tertera pada kemasan produkmu:',
            style: TextStyle(color: Colors.black87, fontSize: 14),
          ),
          const SizedBox(height: 8),
          if (_isLoadingCatalog)
            const Row(
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 8),
                Text(
                  'Memuat katalog bahan...',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            )
          else if (_catalogError != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _catalogError!,
                      style: const TextStyle(fontSize: 12, color: Colors.red),
                    ),
                  ),
                  TextButton(
                    onPressed: _loadIngredients,
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            )
          else
            Text(
              'Katalog aktif: ${_allIngredients.length} bahan tersedia.',
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFFE06388),
                fontWeight: FontWeight.w600,
              ),
            ),
          const SizedBox(height: 12),
          Form(
            key: _formKey,
            child: TextFormField(
              controller: _controller,
              maxLines: 4,
              validator: (value) {
                if ((value ?? '').trim().isEmpty) {
                  return 'Daftar kandungan tidak boleh kosong.';
                }
                return null;
              },
              decoration: InputDecoration(
                hintText:
                    'Contoh: Aqua, Niacinamide, Salicylic Acid, Ceramide, Fragrance',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFF3D1DC)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              ActionChip(
                label: const Text('+ Contoh Produk Acne'),
                backgroundColor: const Color(0xFFFCE4EC),
                onPressed: () {
                  _controller.text =
                      'Aqua, Niacinamide, Salicylic Acid, Centella Asiatica, Fragrance';
                },
              ),
              ActionChip(
                label: const Text('+ Contoh Hydrating'),
                backgroundColor: const Color(0xFFFCE4EC),
                onPressed: () {
                  _controller.text =
                      'Aqua, Hyaluronic Acid, Ceramide, Panthenol, Niacinamide';
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _isLoadingCatalog ? null : _analyzeText,
            child: const Text('Analisis Kandungan'),
          ),
          const SizedBox(height: 24),
          if (_hasAnalyzed) ...[
            Text(
              'Hasil Analisis (${_matched.length} bahan dikenali)',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF4A2535),
              ),
            ),
            const SizedBox(height: 12),
            if (_matched.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'Belum ada bahan aktif utama yang cocok di database. Coba ketik nama bahan seperti Niacinamide, Retinol, Salicylic Acid, atau Ceramide.',
                ),
              ),
            ..._matched.map((item) {
              final suitability = item.evaluateForSkinType(widget.skinType);

              Color badgeColor = Colors.green;
              IconData suitabilityIcon = Icons.check_circle_outline;
              if (suitability.level == 'warning') {
                badgeColor = Colors.orange;
                suitabilityIcon = Icons.info_outline;
              } else if (suitability.level == 'danger') {
                badgeColor = Colors.red;
                suitabilityIcon = Icons.warning_amber_rounded;
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFF3D1DC)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF4A2535),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            suitability.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: badgeColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.category,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFE06388),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.benefit,
                      style: const TextStyle(fontSize: 13, height: 1.4),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(suitabilityIcon, size: 16, color: badgeColor),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              suitability.note,
                              style: TextStyle(
                                fontSize: 12,
                                color: badgeColor,
                                fontWeight: FontWeight.w500,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (item.source.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Sumber: ${item.source}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.black45,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

// 2. HALAMAN MIX CHECKER (DATA DINAMIS SESUAI JENIS KULIT)
class MixCheckerScreen extends StatefulWidget {
  final String skinType;

  const MixCheckerScreen({
    super.key,
    this.skinType = 'Normal Skin',
  });

  @override
  State<MixCheckerScreen> createState() => _MixCheckerScreenState();
}

class _MixCheckerScreenState extends State<MixCheckerScreen> {
  static const String _customOption = '__custom__';

  final CatalogService _catalogService = CatalogService();
  final TextEditingController _firstCustomCtrl = TextEditingController();
  final TextEditingController _secondCustomCtrl = TextEditingController();

  MixCheckData? _data;
  String? _firstSelection;
  String? _secondSelection;
  bool _hasAnalyzed = false;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _firstCustomCtrl.dispose();
    _secondCustomCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await _catalogService.getMixCheckData();
      if (!mounted) return;
      setState(() {
        _data = data;
        _firstSelection = null;
        _secondSelection = null;
        _hasAnalyzed = false;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat data Mix Checker: $e';
        _isLoading = false;
      });
    }
  }

  void _swapActives() {
    if (_firstSelection == null && _secondSelection == null) return;
    final oldFirstSel = _firstSelection;
    final oldSecondSel = _secondSelection;
    final oldFirstText = _firstCustomCtrl.text;
    final oldSecondText = _secondCustomCtrl.text;
    setState(() {
      _firstSelection = oldSecondSel;
      _secondSelection = oldFirstSel;
      _firstCustomCtrl.text = oldSecondText;
      _secondCustomCtrl.text = oldFirstText;
    });
  }

  void _resetSelection() {
    FocusScope.of(context).unfocus();
    setState(() {
      _firstSelection = null;
      _secondSelection = null;
      _firstCustomCtrl.clear();
      _secondCustomCtrl.clear();
      _hasAnalyzed = false;
    });
  }

  void _runAnalysis() {
    FocusScope.of(context).unfocus();
    setState(() {
      _hasAnalyzed = true;
    });
  }

  String _resolvedInput(String? selection, TextEditingController ctrl) {
    if (selection == null) return '';
    if (selection == _customOption) {
      return ctrl.text.trim();
    }
    return selection;
  }

  String? _matchKnownIngredient(String input, List<String> knownNames) {
    final clean = input.trim().toLowerCase();
    if (clean.isEmpty) return null;

    // 1. Cocok persis (tidak peduli huruf besar/kecil)
    for (final name in knownNames) {
      if (name.toLowerCase() == clean) return name;
    }

    // 2. Singkatan / alias umum yang memetakan ke nama asli di database
    const aliases = <String, String>{
      'vit c': 'vitamin c',
      'ascorbic acid': 'vitamin c',
      'l-ascorbic acid': 'vitamin c',
      'vit b3': 'niacinamide',
      'vitamin b3': 'niacinamide',
      'bha': 'salicylic acid',
      'bpo': 'benzoyl peroxide',
      'ha': 'hyaluronic acid',
      'cica': 'centella asiatica',
    };
    final aliasTarget = aliases[clean];
    if (aliasTarget != null) {
      for (final name in knownNames) {
        if (name.toLowerCase().contains(aliasTarget)) return name;
      }
    }

    // 3. Awalan unik (min. 4 huruf) agar kata umum seperti "acid" tidak salah cocok
    const genericWords = {'acid', 'vitamin', 'skin', 'extract', 'water', 'aqua'};
    if (clean.length >= 4 && !genericWords.contains(clean)) {
      for (final name in knownNames) {
        if (name.toLowerCase().startsWith(clean)) return name;
      }
      if (clean.split(' ').length >= 2) {
        for (final name in knownNames) {
          if (name.toLowerCase().contains(clean)) return name;
        }
      }
    }
    return null;
  }

  List<MapEntry<String, String>> _getPopularPairs(List<MixRule> rules) {
    final seen = <String>{};
    final pairs = <MapEntry<String, String>>[];
    for (final rule in rules) {
      final a = rule.ingredientA.trim();
      final b = rule.ingredientB.trim();
      if (a.isEmpty || b.isEmpty || a.toLowerCase() == b.toLowerCase()) continue;
      final lowA = a.toLowerCase();
      final lowB = b.toLowerCase();
      final pairKey = lowA.compareTo(lowB) < 0 ? '$lowA|$lowB' : '$lowB|$lowA';
      if (seen.add(pairKey)) {
        pairs.add(MapEntry(a, b));
      }
      if (pairs.length >= 8) break;
    }
    return pairs;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mix Checker')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Color(0xFFE06388)),
            SizedBox(height: 12),
            Text(
              'Memuat data Mix Checker...',
              style: TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFF3D1DC)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 40,
                  color: Color(0xFFE06388),
                ),
                const SizedBox(height: 10),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black87, fontSize: 13),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _loadData,
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final data = _data;
    final activeNames = (data?.activeNames ?? [])
        .where((name) => name != _customOption)
        .toSet()
        .toList();
    final allIngredientNames = (data?.allIngredients ?? [])
        .map((item) => item.name)
        .where((name) => name != _customOption)
        .toSet()
        .toList();

    if (data == null ||
        (activeNames.isEmpty &&
            allIngredientNames.isEmpty &&
            data.rules.isEmpty)) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFF3D1DC)),
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.science_outlined,
                  size: 40,
                  color: Color(0xFFE06388),
                ),
                SizedBox(height: 10),
                Text(
                  'Data bahan aktif belum tersedia saat ini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final dropdownValues = [...activeNames, _customOption];
    final firstSel =
        (_firstSelection != null && dropdownValues.contains(_firstSelection))
            ? _firstSelection
            : null;
    final secondSel =
        (_secondSelection != null && dropdownValues.contains(_secondSelection))
            ? _secondSelection
            : null;

    final rawFirst = _resolvedInput(firstSel, _firstCustomCtrl);
    final rawSecond = _resolvedInput(secondSel, _secondCustomCtrl);
    final canAnalyze = rawFirst.isNotEmpty && rawSecond.isNotEmpty;
    final hasAnyInput = firstSel != null || secondSel != null;

    final matchedFirst = firstSel == null
        ? null
        : (firstSel == _customOption
            ? _matchKnownIngredient(rawFirst, allIngredientNames)
            : firstSel);
    final matchedSecond = secondSel == null
        ? null
        : (secondSel == _customOption
            ? _matchKnownIngredient(rawSecond, allIngredientNames)
            : secondSel);

    final lookupFirst = matchedFirst ?? rawFirst;
    final lookupSecond = matchedSecond ?? rawSecond;
    final popularPairs = _getPopularPairs(data.rules);

    Widget resultWidget;
    if (!_hasAnalyzed || !canAnalyze) {
      resultWidget = _buildWaitingCard(canAnalyze: canAnalyze);
    } else if (lookupFirst.toLowerCase() == lookupSecond.toLowerCase()) {
      resultWidget = _buildNeutralCard(
        badgeLabel: 'INFO',
        title: 'Bahan yang Sama Dipilih',
        icon: Icons.info_outline_rounded,
        message:
            'Kedua kolom mengarah ke $lookupFirst. Pilih dua bahan aktif yang berbeda untuk mengecek kecocokan layering.',
      );
    } else {
      final result =
          _catalogService.evaluateMix(data.rules, lookupFirst, lookupSecond);
      final infoA = matchedFirst == null
          ? null
          : data.findIngredientByName(matchedFirst);
      final infoB = matchedSecond == null
          ? null
          : data.findIngredientByName(matchedSecond);

      if (result.id == 'unknown' &&
          (matchedFirst == null || matchedSecond == null)) {
        final missingList = <String>[
          if (matchedFirst == null) rawFirst,
          if (matchedSecond == null) rawSecond,
        ];
        resultWidget = _buildUnknownResultCard(
          rawFirst: lookupFirst,
          rawSecond: lookupSecond,
          missingNames: missingList,
          infoA: infoA,
          infoB: infoB,
        );
      } else {
        final matchNotes = <String>[
          if (firstSel == _customOption &&
              matchedFirst != null &&
              rawFirst.toLowerCase() != matchedFirst.toLowerCase())
            '"$rawFirst" dicocokkan dengan $matchedFirst',
          if (secondSel == _customOption &&
              matchedSecond != null &&
              rawSecond.toLowerCase() != matchedSecond.toLowerCase())
            '"$rawSecond" dicocokkan dengan $matchedSecond',
        ];
        resultWidget = _buildResultCard(
          result: result,
          first: lookupFirst,
          second: lookupSecond,
          infoA: infoA,
          infoB: infoB,
          matchNote: matchNotes.isEmpty ? null : matchNotes.join(' • '),
        );
      }
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildIntroCard(activeNames.length, allIngredientNames.length),
        const SizedBox(height: 16),
        _buildCombinerCard(
          activeNames,
          firstSel,
          secondSel,
          canSwap: hasAnyInput,
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: canAnalyze ? _runAnalysis : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE06388),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFFF3D1DC),
                  disabledForegroundColor:
                      const Color(0xFF4A2535).withValues(alpha: 0.45),
                  elevation: canAnalyze ? 1 : 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.search_rounded, size: 20),
                label: const Text(
                  'Cek Kecocokan',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            if (hasAnyInput) ...[
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: _resetSelection,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFE06388),
                  side: const BorderSide(color: Color(0xFFF3D1DC)),
                  backgroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Reset',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 18),
        resultWidget,
        if (popularPairs.isNotEmpty) ...[
          const SizedBox(height: 22),
          _buildPopularSection(
            popularPairs,
            activeNames,
            _hasAnalyzed ? lookupFirst : null,
            _hasAnalyzed ? lookupSecond : null,
          ),
        ],
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF5F8),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFF3D1DC)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: Color(0xFFE06388),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Setiap kulit bisa bereaksi berbeda. Tetap lakukan patch test sebelum mencoba kombinasi bahan aktif baru, terutama untuk kulit sensitif.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildIntroCard(int activeCount, int totalCount) {
    final description = activeCount == totalCount
        ? 'Pilih dari $activeCount bahan aktif atau pilih Lainnya untuk menulis sendiri.'
        : 'Pilih dari $activeCount bahan aktif di dropdown ($totalCount total bahan) atau pilih Lainnya.';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF0F5), Color(0xFFFCE4EC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3D1DC)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cek Kecocokan Bahan Aktif',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4A2535),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Colors.black54,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF3D1DC)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.face_retouching_natural,
                        size: 14,
                        color: Color(0xFFE06388),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'Disesuaikan untuk: ${widget.skinType}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF4A2535),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCombinerCard(
    List<String> activeNames,
    String? firstSel,
    String? secondSel, {
    required bool canSwap,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF3D1DC)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0FE06388),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildDropdownField(
            step: '1',
            label: 'Bahan Aktif Pertama',
            hintText: 'Pilih bahan aktif pertama...',
            selection: firstSel,
            names: activeNames,
            customController: _firstCustomCtrl,
            onChanged: (val) {
              setState(() {
                _firstSelection = val;
                _hasAnalyzed = false;
              });
            },
            onCustomChanged: () {
              setState(() {
                _hasAnalyzed = false;
              });
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                const Expanded(
                  child: Divider(color: Color(0xFFF3D1DC), thickness: 1),
                ),
                const SizedBox(width: 10),
                Material(
                  color: canSwap
                      ? const Color(0xFFFCE4EC)
                      : const Color(0xFFF7EEF1),
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    onTap: canSwap ? _swapActives : null,
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.swap_vert_rounded,
                            size: 16,
                            color: canSwap
                                ? const Color(0xFFE06388)
                                : Colors.black26,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Tukar',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: canSwap
                                  ? const Color(0xFF4A2535)
                                  : Colors.black38,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Divider(color: Color(0xFFF3D1DC), thickness: 1),
                ),
              ],
            ),
          ),
          _buildDropdownField(
            step: '2',
            label: 'Bahan Aktif Kedua',
            hintText: 'Pilih bahan aktif kedua...',
            selection: secondSel,
            names: activeNames,
            customController: _secondCustomCtrl,
            onChanged: (val) {
              setState(() {
                _secondSelection = val;
                _hasAnalyzed = false;
              });
            },
            onCustomChanged: () {
              setState(() {
                _hasAnalyzed = false;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownField({
    required String step,
    required String label,
    required String hintText,
    required String? selection,
    required List<String> names,
    required TextEditingController customController,
    required ValueChanged<String?> onChanged,
    required VoidCallback onCustomChanged,
  }) {
    final isCustom = selection == _customOption;
    final isFilled = isCustom
        ? customController.text.trim().isNotEmpty
        : selection != null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCustom
              ? const Color(0xFFE06388).withValues(alpha: 0.65)
              : const Color(0xFFF3D1DC),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: isFilled
                      ? const Color(0xFFE06388)
                      : const Color(0xFFFCE4EC),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  step,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isFilled ? Colors.white : const Color(0xFFE06388),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 2),
                    DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selection,
                        isExpanded: true,
                        isDense: true,
                        hint: Text(
                          hintText,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.normal,
                            color: Colors.black38,
                          ),
                        ),
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Color(0xFFE06388),
                        ),
                        borderRadius: BorderRadius.circular(16),
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF4A2535),
                        ),
                        items: [
                          ...names.map(
                            (name) => DropdownMenuItem<String>(
                              value: name,
                              child: Text(
                                name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const DropdownMenuItem<String>(
                            value: _customOption,
                            child: Row(
                              children: [
                                Icon(
                                  Icons.edit_outlined,
                                  size: 16,
                                  color: Color(0xFFE06388),
                                ),
                                SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Lainnya (Tulis Sendiri)',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Color(0xFFE06388),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        onChanged: onChanged,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isCustom) ...[
            const SizedBox(height: 10),
            TextField(
              controller: customController,
              onChanged: (_) => onCustomChanged(),
              textInputAction: TextInputAction.done,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF4A2535),
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: 'Tulis nama bahan aktif (cth: Azelaic Acid, Ceramide)',
                hintStyle: const TextStyle(
                  fontSize: 12.5,
                  color: Colors.black38,
                  fontWeight: FontWeight.normal,
                ),
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                suffixIcon: customController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Colors.black45,
                        ),
                        onPressed: () {
                          customController.clear();
                          onCustomChanged();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFF3D1DC)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFF3D1DC)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFFE06388),
                    width: 1.4,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWaitingCard({required bool canAnalyze}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF3D1DC)),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: Color(0xFFFCE4EC),
              shape: BoxShape.circle,
            ),
            child: Icon(
              canAnalyze ? Icons.touch_app_rounded : Icons.science_outlined,
              color: const Color(0xFFE06388),
              size: 26,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            canAnalyze ? 'Siap Dianalisis!' : 'Belum Ada Bahan Dipilih',
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.bold,
              color: Color(0xFF4A2535),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            canAnalyze
                ? 'Tekan tombol "Cek Kecocokan" di atas untuk melihat hasil analisis sesuai ${widget.skinType}.'
                : 'Pilih atau tulis 2 bahan aktif di atas, lalu tekan tombol "Cek Kecocokan" — atau ketuk kombinasi populer di bawah.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: Colors.black54,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNeutralCard({
    required String badgeLabel,
    required String title,
    required IconData icon,
    required String message,
  }) {
    const accentColor = Color(0xFF5C6BC0);
    const bgColor = Color(0xFFF4F5FC);
    const borderColor = Color(0xFFD5D9F2);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 1.4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: accentColor, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badgeLabel,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                      color: accentColor,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.bold,
                    color: accentColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.black87,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnknownResultCard({
    required String rawFirst,
    required String rawSecond,
    required List<String> missingNames,
    IngredientInfo? infoA,
    IngredientInfo? infoB,
  }) {
    const accentColor = Color(0xFF5C6BC0);
    const bgColor = Color(0xFFF4F5FC);
    const borderColor = Color(0xFFD5D9F2);
    final knownIngredients = <IngredientInfo>[
      ?infoA,
      ?infoB,
    ];
    final sources = <String>{
      for (final info in knownIngredients)
        if (info.source.isNotEmpty) info.source,
    }.toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.help_outline_rounded,
                  color: accentColor,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'CEK MANUAL',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                          color: accentColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Belum Ada di Database',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _buildPairChip(rawFirst, borderColor),
              const Icon(Icons.add_rounded, size: 16, color: accentColor),
              _buildPairChip(rawSecond, borderColor),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Data untuk ${missingNames.join(' & ')} belum ditemukan. Jangan langsung menganggapnya aman untuk ditumpuk—bila salah satunya bahan aktif kuat, pisahkan waktu pemakaian.',
            style: const TextStyle(
              fontSize: 13,
              color: Colors.black87,
              height: 1.48,
            ),
          ),
          if (knownIngredients.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Kecocokan Bahan yang Terdata (${widget.skinType})',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFF4A2535),
              ),
            ),
            const SizedBox(height: 8),
            for (int i = 0; i < knownIngredients.length; i++) ...[
              _buildIngredientSuitabilityTile(knownIngredients[i]),
              if (i < knownIngredients.length - 1) const SizedBox(height: 8),
            ],
          ],
          if (sources.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Sumber: ${sources.join(' • ')}',
              style: const TextStyle(
                fontSize: 11,
                color: Colors.black45,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResultCard({
    required MixRule result,
    required String first,
    required String second,
    IngredientInfo? infoA,
    IngredientInfo? infoB,
    String? matchNote,
  }) {
    Color accentColor = const Color(0xFF2E7D32);
    Color bgColor = const Color(0xFFF1F8F2);
    Color borderColor = const Color(0xFFC8E6C9);
    IconData statusIcon = Icons.check_circle_rounded;
    String badgeLabel = 'AMAN';

    if (result.id == 'unknown') {
      accentColor = const Color(0xFF5C6BC0);
      bgColor = const Color(0xFFF4F5FC);
      borderColor = const Color(0xFFD5D9F2);
      statusIcon = Icons.help_outline_rounded;
      badgeLabel = 'CEK MANUAL';
    } else if (result.level == 'warning') {
      accentColor = const Color(0xFFEF6C00);
      bgColor = const Color(0xFFFFF8EE);
      borderColor = const Color(0xFFFFE0B2);
      statusIcon = Icons.warning_amber_rounded;
      badgeLabel = 'HATI-HATI';
    } else if (result.level == 'danger') {
      accentColor = const Color(0xFFC62828);
      bgColor = const Color(0xFFFFF3F3);
      borderColor = const Color(0xFFFFCDD2);
      statusIcon = Icons.cancel_rounded;
      badgeLabel = 'HINDARI';
    }

    final skinRuleNote = result.noteForSkinType(widget.skinType);
    final knownIngredients = <IngredientInfo>[
      ?infoA,
      ?infoB,
    ];
    final sources = <String>{
      if (result.source.isNotEmpty) result.source,
      for (final info in knownIngredients)
        if (info.source.isNotEmpty) info.source,
    }.toList();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(statusIcon, color: accentColor, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        badgeLabel,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                          color: accentColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      result.status,
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _buildPairChip(first, borderColor),
              Icon(Icons.add_rounded, size: 16, color: accentColor),
              _buildPairChip(second, borderColor),
            ],
          ),
          if (matchNote != null) ...[
            const SizedBox(height: 6),
            Text(
              matchNote,
              style: TextStyle(
                fontSize: 11.5,
                color: accentColor,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          const SizedBox(height: 14),
          const Text(
            'Penjelasan Kombinasi',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: Color(0xFF4A2535),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            result.explanation,
            style: const TextStyle(
              fontSize: 13.5,
              color: Colors.black87,
              height: 1.5,
            ),
          ),
          if (skinRuleNote != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.face_retouching_natural,
                    size: 18,
                    color: accentColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Catatan Kombinasi untuk ${widget.skinType}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF4A2535),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          skinRuleNote,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Colors.black87,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (knownIngredients.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Kecocokan Tiap Bahan untuk ${widget.skinType}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFF4A2535),
              ),
            ),
            const SizedBox(height: 8),
            for (int i = 0; i < knownIngredients.length; i++) ...[
              _buildIngredientSuitabilityTile(knownIngredients[i]),
              if (i < knownIngredients.length - 1) const SizedBox(height: 8),
            ],
          ],
          if (result.usageTip.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 18,
                    color: accentColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Saran Pemakaian',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF4A2535),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          result.usageTip,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Colors.black87,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (sources.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Sumber: ${sources.join(' • ')}',
              style: const TextStyle(
                fontSize: 11,
                color: Colors.black45,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildIngredientSuitabilityTile(IngredientInfo info) {
    final suitability = info.evaluateForSkinType(widget.skinType);

    Color badgeColor = const Color(0xFF2E7D32);
    IconData suitabilityIcon = Icons.check_circle_outline_rounded;
    if (suitability.level == 'warning') {
      badgeColor = const Color(0xFFEF6C00);
      suitabilityIcon = Icons.info_outline_rounded;
    } else if (suitability.level == 'danger') {
      badgeColor = const Color(0xFFC62828);
      suitabilityIcon = Icons.warning_amber_rounded;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: badgeColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(suitabilityIcon, size: 17, color: badgeColor),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  info.name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4A2535),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  suitability.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            suitability.note,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.black87,
              height: 1.38,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPairChip(String text, Color borderColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFF4A2535),
        ),
      ),
    );
  }

  Widget _buildPopularSection(
    List<MapEntry<String, String>> pairs,
    List<String> activeNames,
    String? activeFirst,
    String? activeSecond,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Cek Cepat Kombinasi Populer',
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.bold,
            color: Color(0xFF4A2535),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: pairs.map((pair) {
            final isSelected = activeFirst != null &&
                activeSecond != null &&
                ((activeFirst.toLowerCase() == pair.key.toLowerCase() &&
                        activeSecond.toLowerCase() ==
                            pair.value.toLowerCase()) ||
                    (activeFirst.toLowerCase() == pair.value.toLowerCase() &&
                        activeSecond.toLowerCase() == pair.key.toLowerCase()));
            return InkWell(
              onTap: () {
                FocusScope.of(context).unfocus();
                setState(() {
                  if (activeNames.contains(pair.key)) {
                    _firstSelection = pair.key;
                    _firstCustomCtrl.clear();
                  } else {
                    _firstSelection = _customOption;
                    _firstCustomCtrl.text = pair.key;
                  }
                  if (activeNames.contains(pair.value)) {
                    _secondSelection = pair.value;
                    _secondCustomCtrl.clear();
                  } else {
                    _secondSelection = _customOption;
                    _secondCustomCtrl.text = pair.value;
                  }
                  _hasAnalyzed = true;
                });
              },
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFFFCE4EC) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFFE06388)
                        : const Color(0xFFF3D1DC),
                    width: isSelected ? 1.4 : 1,
                  ),
                ),
                child: Text(
                  '${pair.key} + ${pair.value}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: const Color(0xFF4A2535),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

// WIDGET FOTO PROFIL (DIPAKAI DI HOME & PROFILE)
class ProfileAvatar extends StatelessWidget {
  final String? avatarUrl;
  final double radius;
  final bool isLoading;

  const ProfileAvatar({
    super.key,
    required this.avatarUrl,
    this.radius = 44,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = radius * 2;
    final url = avatarUrl?.trim() ?? '';

    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFFFCE4EC),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (url.isNotEmpty)
            Image.network(
              url,
              key: ValueKey(url),
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return const Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFFE06388),
                    ),
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) => Icon(
                Icons.face_3,
                size: radius * 1.1,
                color: const Color(0xFFE06388),
              ),
            )
          else
            Icon(
              Icons.face_3,
              size: radius * 1.1,
              color: const Color(0xFFE06388),
            ),
          if (isLoading)
            Container(
              color: Colors.black26,
              child: const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// 3. HALAMAN PROFIL PENGGUNA
class ProfileTabScreen extends StatelessWidget {
  final String userName;
  final String skinType;
  final String? avatarUrl;
  final bool isUploadingAvatar;
  final VoidCallback onPickAvatarFromGallery;
  final VoidCallback onPickAvatarFromCamera;
  final VoidCallback onRemoveAvatar;
  final ValueChanged<String> onSkinTypeChanged;
  final ValueChanged<String> onNameChanged;
  final VoidCallback onOpenReminder;
  final VoidCallback onLogout;

  const ProfileTabScreen({
    super.key,
    required this.userName,
    required this.skinType,
    required this.avatarUrl,
    required this.isUploadingAvatar,
    required this.onPickAvatarFromGallery,
    required this.onPickAvatarFromCamera,
    required this.onRemoveAvatar,
    required this.onSkinTypeChanged,
    required this.onNameChanged,
    required this.onOpenReminder,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Center(
          child: Text(
            'Profile',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF4A2535),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: GestureDetector(
            onTap: isUploadingAvatar
                ? null
                : () => _showAvatarOptionsSheet(context),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                ProfileAvatar(
                  avatarUrl: avatarUrl,
                  radius: 46,
                  isLoading: isUploadingAvatar,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE06388),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2.5),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Center(
          child: TextButton(
            onPressed: isUploadingAvatar
                ? null
                : () => _showAvatarOptionsSheet(context),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              isUploadingAvatar ? 'Mengunggah foto...' : 'Ganti Foto Profil',
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFFE06388),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            userName,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF4A2535),
            ),
          ),
        ),
        Center(
          child: Text(
            skinType,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFFE06388),
            ),
          ),
        ),
        const SizedBox(height: 24),
        _menuTile(
          icon: Icons.face_retouching_natural,
          title: 'My Skin Type',
          subtitle: skinType,
          onTap: () => _showChangeSkinDialog(context),
        ),
        _menuTile(
          icon: Icons.history,
          title: 'Skincare History',
          subtitle: 'View your skincare activity',
          onTap: () => _showHistorySheet(context),
        ),
        _menuTile(
          icon: Icons.notifications_none,
          title: 'Notifications',
          subtitle: 'Manage reminder settings',
          onTap: onOpenReminder,
        ),
        _menuTile(
          icon: Icons.settings_outlined,
          title: 'Settings',
          subtitle: 'Edit profile name & preferences',
          onTap: () => _showEditNameDialog(context),
        ),
        _menuTile(
          icon: Icons.info_outline,
          title: 'About App',
          subtitle: 'SmartSkincare v1.0',
          onTap: () {
            showAboutDialog(
              context: context,
              applicationName: 'SmartSkincare',
              applicationVersion: 'v1.0',
              children: const [
                Text('Aplikasi Perawatan Kulit Cerdas Berbasis Flutter.'),
              ],
            );
          },
        ),
        Container(
          margin: const EdgeInsets.only(top: 8, bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.red.shade100),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.red.shade50,
              child: const Icon(Icons.logout, color: Colors.red),
            ),
            title: const Text(
              'Logout',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            subtitle: const Text(
              'Keluar dari akun saat ini',
              style: TextStyle(fontSize: 12),
            ),
            onTap: () => _showLogoutDialog(context),
          ),
        ),
      ],
    );
  }

  Widget _menuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF3D1DC)),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFFCE4EC),
          child: Icon(icon, color: const Color(0xFFE06388)),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }

  void _showAvatarOptionsSheet(BuildContext context) {
    final hasAvatar = (avatarUrl?.trim() ?? '').isNotEmpty;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ubah Foto Profil',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF4A2535),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFCE4EC),
                  child: Icon(
                    Icons.photo_library_outlined,
                    color: Color(0xFFE06388),
                  ),
                ),
                title: const Text('Pilih dari Galeri'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  onPickAvatarFromGallery();
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFCE4EC),
                  child: Icon(
                    Icons.camera_alt_outlined,
                    color: Color(0xFFE06388),
                  ),
                ),
                title: const Text('Ambil dari Kamera'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  onPickAvatarFromCamera();
                },
              ),
              if (hasAvatar)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: Colors.red.shade50,
                    child: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                  ),
                  title: const Text(
                    'Hapus Foto Profil',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    onRemoveAvatar();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showChangeSkinDialog(BuildContext context) {
    final types = [
      'Normal Skin',
      'Oily Skin',
      'Dry Skin',
      'Combination Skin',
      'Sensitive Skin',
      'Acne Skin',
    ];
    showDialog(
      context: context,
      builder: (_) => SimpleDialog(
        title: const Text('Ubah Jenis Kulit'),
        children: types
            .map(
              (t) => SimpleDialogOption(
                onPressed: () {
                  onSkinTypeChanged(t);
                  Navigator.pop(context);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(t),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  void _showEditNameDialog(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final ctrl = TextEditingController(text: userName);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Ubah Nama Profil'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            validator: AuthService.validateName,
            decoration: const InputDecoration(labelText: 'Nama Lengkap'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              onNameChanged(ctrl.text.trim());
              Navigator.pop(context);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Konfirmasi Logout'),
        content: const Text('Yakin ingin keluar dari akun SmartSkincare ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              onLogout();
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  void _showHistorySheet(BuildContext context) {
    final historyFuture = RoutineService().getHistory();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Skincare History',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            FutureBuilder<List<HistoryItem>>(
              future: historyFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Gagal memuat riwayat: ${snapshot.error}',
                      style: const TextStyle(color: Colors.red),
                    ),
                  );
                }
                final items = snapshot.data ?? [];
                if (items.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Belum ada riwayat aktivitas skincare. Coba analisis kulit atau centang rutinitasmu.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  );
                }
                return ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final d = item.createdAt;
                      final dateText =
                          '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} • ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.check_circle,
                          color: Color(0xFFE06388),
                        ),
                        title: Text(item.title),
                        subtitle: Text(
                          item.note.isEmpty
                              ? dateText
                              : '${item.note} • $dateText',
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}