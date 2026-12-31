import 'dart:convert';
import 'dart:io';

import '../models/launcher_models.dart';

/// Offline-first, keyless local weather fetcher using Open-Meteo (no account, no API key).
class WeatherService {
  WeatherService._();

  static Future<WeatherSnapshot> fetchByCity(
    String city, {
    WeatherSnapshot? cached,
  }) async {
    final trimmed = city.trim();
    if (trimmed.isEmpty) {
      return cached ?? _fallback('Local');
    }

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final geoUri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
        'name': trimmed,
        'count': '1',
        'language': 'en',
        'format': 'json',
      });
      final geoReq = await client.getUrl(geoUri);
      final geoResp = await geoReq.close();
      if (geoResp.statusCode != 200) return cached ?? _fallback(trimmed);
      final geoBody = await utf8.decoder.bind(geoResp).join();
      final geoJson = jsonDecode(geoBody) as Map<String, dynamic>;
      final results = geoJson['results'] as List<dynamic>? ?? [];
      if (results.isEmpty) return cached ?? _fallback(trimmed);
      final first = results.first as Map<String, dynamic>;
      final lat = (first['latitude'] as num).toDouble();
      final lon = (first['longitude'] as num).toDouble();
      final name = first['name'] as String? ?? trimmed;

      final weatherUri = Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': lat.toStringAsFixed(3),
        'longitude': lon.toStringAsFixed(3),
        'current': 'temperature_2m,relative_humidity_2m,is_day,weather_code,wind_speed_10m',
      });
      final wReq = await client.getUrl(weatherUri);
      final wResp = await wReq.close();
      if (wResp.statusCode != 200) return cached ?? _fallback(name);
      final wBody = await utf8.decoder.bind(wResp).join();
      final wJson = jsonDecode(wBody) as Map<String, dynamic>;
      final cur = wJson['current'] as Map<String, dynamic>? ?? {};
      final code = (cur['weather_code'] as num?)?.toInt() ?? 0;

      return WeatherSnapshot(
        city: name,
        tempC: (cur['temperature_2m'] as num?)?.toDouble() ?? 22.0,
        condition: _describeCode(code),
        humidity: (cur['relative_humidity_2m'] as num?)?.toInt() ?? 52,
        windKmh: (cur['wind_speed_10m'] as num?)?.toDouble() ?? 8.0,
        isDay: ((cur['is_day'] as num?)?.toInt() ?? 1) == 1,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        isOfflineFallback: false,
      );
    } catch (_) {
      return cached ?? _fallback(trimmed);
    } finally {
      client.close(force: true);
    }
  }

  /// Lightweight connectivity latency check (returns ms or -1 if offline).
  static Future<int> measureLatencyMs() async {
    final sw = Stopwatch()..start();
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final req = await client.headUrl(Uri.https('api.open-meteo.com', '/v1/forecast'));
      final resp = await req.close();
      await resp.drain<void>();
      sw.stop();
      return sw.elapsedMilliseconds;
    } catch (_) {
      return -1;
    } finally {
      client.close(force: true);
    }
  }

  static WeatherSnapshot _fallback(String city) => WeatherSnapshot(
    city: city,
    tempC: 24,
    condition: 'Offline cache',
    humidity: 54,
    windKmh: 9,
    isDay: DateTime.now().hour >= 6 && DateTime.now().hour < 19,
    updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    isOfflineFallback: true,
  );

  static String _describeCode(int code) {
    if (code == 0) return 'Clear sky';
    if (code <= 3) return 'Partly cloudy';
    if (code <= 48) return 'Misty';
    if (code <= 57) return 'Light drizzle';
    if (code <= 67) return 'Rain';
    if (code <= 77) return 'Snow';
    if (code <= 82) return 'Showers';
    if (code <= 86) return 'Snow showers';
    return 'Thunderstorm';
  }
}
