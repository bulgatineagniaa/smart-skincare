class IngredientSuitability {
  final String label;
  final String level; // 'safe', 'warning', 'danger'
  final String note;

  const IngredientSuitability({
    required this.label,
    required this.level,
    required this.note,
  });
}

class IngredientInfo {
  final String id;
  final String name;
  final String category;
  final String status;
  final String benefit;
  final bool isActiveForMix;
  final List<String> goodFor;
  final List<String> avoidFor;
  final String source;

  const IngredientInfo({
    required this.id,
    required this.name,
    required this.category,
    required this.status,
    required this.benefit,
    this.isActiveForMix = false,
    this.goodFor = const [],
    this.avoidFor = const [],
    this.source = '',
  });

  static List<String> _parseSkinTypeList(dynamic raw) {
    if (raw == null) return const [];
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    final cleaned = raw
        .toString()
        .replaceAll('{', '')
        .replaceAll('}', '')
        .replaceAll('"', '');
    return cleaned
        .split(RegExp(r'[,;]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  static Set<String> _extractSkinKeys(List<String> items) {
    final keys = <String>{};
    for (final item in items) {
      final text = item.toLowerCase();
      if (text.contains('all') || text.contains('semua')) keys.add('all');
      if (text.contains('sensitive') || text.contains('sensitif')) {
        keys.add('sensitive');
      }
      if (text.contains('acne') || text.contains('jerawat')) keys.add('acne');
      if (text.contains('combination') || text.contains('kombinasi')) {
        keys.add('combination');
      }
      if (text.contains('oily') || text.contains('berminyak')) {
        keys.add('oily');
      }
      if (text.contains('dry') || text.contains('kering')) keys.add('dry');
      if (text.contains('normal')) keys.add('normal');
    }
    return keys;
  }

  IngredientSuitability evaluateForSkinType(String skinType) {
    final userKeys = _extractSkinKeys([skinType]);
    final goodKeys = _extractSkinKeys(goodFor);
    final avoidKeys = _extractSkinKeys(avoidFor);
    final lowerStatus = status.toLowerCase();

    final isAvoidMatch = userKeys.any((k) => avoidKeys.contains(k));
    final isGoodMatch =
        goodKeys.contains('all') || userKeys.any((k) => goodKeys.contains(k));

    if (isAvoidMatch) {
      return IngredientSuitability(
        label: 'Hindari',
        level: 'danger',
        note:
            'Kurang disarankan untuk $skinType; berpotensi membuat kulit kering atau memicu iritasi.',
      );
    }

    if (lowerStatus.contains('hindari') && userKeys.contains('sensitive')) {
      return const IngredientSuitability(
        label: 'Hindari',
        level: 'danger',
        note: 'Berpotensi memicu iritasi pada kulit sensitif.',
      );
    }

    if (isGoodMatch) {
      if (lowerStatus.contains('perhatian')) {
        return IngredientSuitability(
          label: 'Cocok',
          level: 'safe',
          note:
              'Cocok untuk $skinType, namun gunakan secara bertahap dan perhatikan reaksi kulit.',
        );
      }
      return IngredientSuitability(
        label: 'Cocok',
        level: 'safe',
        note: 'Direkomendasikan untuk membantu merawat $skinType.',
      );
    }

    if (lowerStatus.contains('perhatian') || lowerStatus.contains('hindari')) {
      return IngredientSuitability(
        label: 'Perlu Perhatian',
        level: 'warning',
        note:
            'Gunakan secara bertahap atau lakukan patch test terlebih dahulu pada $skinType.',
      );
    }

    return IngredientSuitability(
      label: 'Aman',
      level: 'safe',
      note:
          'Umumnya aman digunakan untuk berbagai jenis kulit termasuk $skinType.',
    );
  }

  factory IngredientInfo.fromMap(Map map) {
    return IngredientInfo(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString().trim() ?? '',
      category: map['category']?.toString().trim() ?? '',
      status: map['status']?.toString().trim() ?? 'Aman',
      benefit: map['benefit']?.toString().trim() ?? '',
      isActiveForMix: map['is_active_for_mix'] == true,
      goodFor: _parseSkinTypeList(map['good_for']),
      avoidFor: _parseSkinTypeList(map['avoid_for']),
      source: map['source']?.toString().trim() ?? '',
    );
  }
}

class MixRule {
  final String id;
  final String ingredientA;
  final String ingredientB;
  final String status;
  final String level;
  final String explanation;
  final String usageTip;
  final String source;
  final Map<String, String> skinNotes;

  const MixRule({
    required this.id,
    required this.ingredientA,
    required this.ingredientB,
    required this.status,
    required this.level,
    required this.explanation,
    this.usageTip = '',
    this.source = '',
    this.skinNotes = const {},
  });

  static Map<String, String> _parseSkinNotes(dynamic raw) {
    if (raw is Map) {
      final result = <String, String>{};
      raw.forEach((key, value) {
        final k = key.toString().trim().toLowerCase();
        final v = value?.toString().trim() ?? '';
        if (k.isNotEmpty && v.isNotEmpty) {
          result[k] = v;
        }
      });
      return result;
    }
    return const {};
  }

  String? noteForSkinType(String skinType) {
    if (skinNotes.isEmpty) return null;

    final exact = skinNotes[skinType.trim().toLowerCase()];
    if (exact != null && exact.isNotEmpty) return exact;

    final userKeys = IngredientInfo._extractSkinKeys([skinType]);
    for (final entry in skinNotes.entries) {
      final entryKeys = IngredientInfo._extractSkinKeys([entry.key]);
      if (userKeys.any((k) => entryKeys.contains(k))) {
        return entry.value;
      }
    }

    if (skinNotes.containsKey('all')) return skinNotes['all'];
    if (skinNotes.containsKey('semua')) return skinNotes['semua'];
    return null;
  }

  factory MixRule.fromMap(Map map) {
    return MixRule(
      id: map['id']?.toString() ?? '',
      ingredientA: map['ingredient_a']?.toString().trim() ?? '',
      ingredientB: map['ingredient_b']?.toString().trim() ?? '',
      status: map['status']?.toString().trim() ?? '',
      level: map['level']?.toString().trim().toLowerCase() ?? 'warning',
      explanation: map['explanation']?.toString().trim() ?? '',
      usageTip: map['usage_tip']?.toString().trim() ?? '',
      source: map['source']?.toString().trim() ?? '',
      skinNotes: _parseSkinNotes(map['skin_notes']),
    );
  }
}