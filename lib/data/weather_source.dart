import '../models/weather.dart';
import 'api_client.dart';
import 'location_source.dart';

abstract interface class WeatherSource {
  /// 실패하면 [ApiException]을 던진다.
  Future<Weather> fetch(Coordinates at);
}

/// 키 없이 쓸 수 있는 Open-Meteo(https://open-meteo.com)에서 현재 날씨를 가져온다.
class OpenMeteoWeatherSource implements WeatherSource {
  const OpenMeteoWeatherSource(this._api);

  static const baseUrl = 'https://api.open-meteo.com';

  final ApiClient _api;

  @override
  Future<Weather> fetch(Coordinates at) async {
    // 날씨에는 동네 단위면 충분하므로 약 10km로 뭉뚱그려 정확한 위치를 보내지 않는다.
    final json = await _api.get(
      '/v1/forecast'
      '?latitude=${at.latitude.toStringAsFixed(1)}'
      '&longitude=${at.longitude.toStringAsFixed(1)}'
      '&current=temperature_2m,weather_code',
    );
    if (json['current'] case {
      'temperature_2m': final num temperature,
      'weather_code': final num code,
    }) {
      return Weather(
        sky: Sky.fromWmoCode(code.toInt()),
        temperature: temperature.toDouble(),
      );
    }
    throw const ApiException('날씨 정보를 읽지 못했어요.');
  }
}
