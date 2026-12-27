import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/uv_weather_model.dart';

class UvWeatherService {
  // Koordinat default (Jakarta). Bisa diganti ke koordinat kota kalian.
  Future<UvWeatherInfo> fetchTodayUv({
    double latitude = -6.2088,
    double longitude = 106.8456,
  }) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'current': 'temperature_2m,relative_humidity_2m',
      'daily': 'uv_index_max',
      'forecast_days': '1',
      'timezone': 'auto',
    });

    final response = await http.get(uri).timeout(
      const Duration(seconds: 10),
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal mengambil data cuaca (${response.statusCode})');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final current = (data['current'] as Map<String, dynamic>?) ?? {};
    final daily = (data['daily'] as Map<String, dynamic>?) ?? {};
    final uvList = daily['uv_index_max'] as List<dynamic>?;
    final uvMax = (uvList != null && uvList.isNotEmpty)
        ? (uvList.first as num?)?.toDouble() ?? 0.0
        : 0.0;

    return UvWeatherInfo(
      uvIndexMax: uvMax,
      temperatureC: (current['temperature_2m'] as num?)?.toDouble() ?? 0.0,
      humidity: (current['relative_humidity_2m'] as num?)?.toDouble() ?? 0.0,
    );
  }
}