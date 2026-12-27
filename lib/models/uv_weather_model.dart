class UvWeatherInfo {
  final double uvIndexMax;
  final double temperatureC;
  final double humidity;

  const UvWeatherInfo({
    required this.uvIndexMax,
    required this.temperatureC,
    required this.humidity,
  });

  String get uvLevel {
    if (uvIndexMax >= 8) return 'UV Sangat Tinggi';
    if (uvIndexMax >= 6) return 'UV Tinggi';
    if (uvIndexMax >= 3) return 'UV Sedang';
    return 'UV Rendah';
  }

  String get skincareAdvice {
    if (uvIndexMax >= 8) {
      return 'UV sangat tinggi hari ini! Wajib pakai sunscreen SPF 50+ dan reapply tiap 2–3 jam.';
    } else if (uvIndexMax >= 6) {
      return 'UV tinggi. Jangan lupa sunscreen sebelum keluar dan reapply di siang hari.';
    } else if (uvIndexMax >= 3) {
      return 'UV sedang. Pakai sunscreen sebelum beraktivitas di luar ruangan.';
    } else if (humidity < 50) {
      return 'Udara agak kering hari ini, pastikan moisturizer cukup untuk menjaga skin barrier.';
    }
    return 'UV cenderung rendah hari ini. Tetap jaga kelembapan kulitmu ya!';
  }
}