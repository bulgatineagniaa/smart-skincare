import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/catalog_models.dart';

class MixCheckData {
  final List<IngredientInfo> allIngredients;
  final List<IngredientInfo> activeIngredients;
  final List<MixRule> rules;

  const MixCheckData({
    required this.allIngredients,
    required this.activeIngredients,
    required this.rules,
  });

  List<String> get activeNames =>
      activeIngredients.map((item) => item.name).toList();

  IngredientInfo? findIngredientByName(String name) {
    final target = name.trim().toLowerCase();
    if (target.isEmpty) return null;
    for (final item in allIngredients) {
      if (item.name.trim().toLowerCase() == target) return item;
    }
    return null;
  }
}

class CatalogService {
  SupabaseClient get _client => Supabase.instance.client;

  Future<List<IngredientInfo>> getIngredients() async {
    final rows = await _client
        .from('ingredients')
        .select()
        .order('name', ascending: true);

    return rows
        .map((row) => IngredientInfo.fromMap(row))
        .where((item) => item.name.trim().isNotEmpty)
        .toList();
  }

  Future<MixCheckData> getMixCheckData() async {
    final ingredientRows = await _client
        .from('ingredients')
        .select()
        .order('name', ascending: true);

    final ruleRows = await _client
        .from('mix_rules')
        .select()
        .order('ingredient_a', ascending: true);

    final allIngredients = ingredientRows
        .map((row) => IngredientInfo.fromMap(row))
        .where((item) => item.name.trim().isNotEmpty)
        .toList();

    final activeIngredients =
        allIngredients.where((item) => item.isActiveForMix).toList();

    final rules = ruleRows.map((row) => MixRule.fromMap(row)).toList();

    return MixCheckData(
      allIngredients: allIngredients,
      activeIngredients: activeIngredients,
      rules: rules,
    );
  }

  MixRule evaluateMix(List<MixRule> rules, String first, String second) {
    final cleanFirst = first.trim().toLowerCase();
    final cleanSecond = second.trim().toLowerCase();

    if (cleanFirst == cleanSecond) {
      return const MixRule(
        id: 'same',
        ingredientA: '',
        ingredientB: '',
        status: 'Bahan yang Sama',
        level: 'safe',
        explanation:
            'Kamu memilih bahan aktif yang sama. Tidak perlu menumpuk dua produk berbeda dengan kandungan aktif ini.',
      );
    }

    for (final rule in rules) {
      final a = rule.ingredientA.trim().toLowerCase();
      final b = rule.ingredientB.trim().toLowerCase();
      final matchNormal = a == cleanFirst && b == cleanSecond;
      final matchReverse = a == cleanSecond && b == cleanFirst;
      if (matchNormal || matchReverse) {
        return rule;
      }
    }

    return const MixRule(
      id: 'unknown',
      ingredientA: '',
      ingredientB: '',
      status: 'Belum Ada Data Kombinasi',
      level: 'warning',
      explanation:
          'Belum ditemukan catatan interaksi untuk pasangan ini. Lakukan patch test atau gunakan di waktu yang berbeda.',
    );
  }
}