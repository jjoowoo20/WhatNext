import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:whatnext/data/api_client.dart';
import 'package:whatnext/data/location_source.dart';
import 'package:whatnext/data/weather_source.dart';
import 'package:whatnext/features/weather/weather_badge.dart';
import 'package:whatnext/features/weather/weather_controller.dart';
import 'package:whatnext/models/activity.dart';
import 'package:whatnext/models/situation.dart';
import 'package:whatnext/models/weather.dart';
import 'package:whatnext/services/recommender.dart';

import 'support/fake_auth.dart';

const _sunny = Weather(sky: Sky.clear, temperature: 20);
const _rainy = Weather(sky: Sky.rain, temperature: 20);

Activity _activity(String id, {required bool isIndoor}) => Activity(
  id: id,
  name: id,
  estimatedCost: 0,
  durationMinutes: 60,
  companions: {Companion.alone},
  moods: {Mood.bored},
  isIndoor: isIndoor,
);

void main() {
  test('날씨 코드를 네 가지로 나눈다', () {
    expect([0, 1].map(Sky.fromWmoCode), everyElement(Sky.clear));
    expect([2, 3, 45, 48].map(Sky.fromWmoCode), everyElement(Sky.cloudy));
    expect(
      [51, 57, 61, 67, 80, 82, 95, 99].map(Sky.fromWmoCode),
      everyElement(Sky.rain),
    );
    expect([71, 75, 77, 85, 86].map(Sky.fromWmoCode), everyElement(Sky.snow));
  });

  group('추천', () {
    List<Recommendation> recommend(Weather? weather) =>
        Recommender(weather: weather).recommend(
          [
            _activity('indoor', isIndoor: true),
            _activity('outdoor', isIndoor: false),
          ],
          const Situation(
            availableMinutes: 60,
            budget: 0,
            companion: Companion.alone,
            mood: Mood.bored,
          ),
        );

    test('맑으면 야외, 궂으면 실내를 먼저 추천한다', () {
      final sunny = recommend(_sunny);
      expect(sunny.first.activity.id, 'outdoor');
      expect(sunny.first.reasons, contains('맑은 날 추천'));

      const harsh = {
        '비 오는 날 추천': _rainy,
        '눈 오는 날 추천': Weather(sky: Sky.snow, temperature: 0),
        '추운 날 추천': Weather(sky: Sky.clear, temperature: 4.9),
        '더운 날 추천': Weather(sky: Sky.clear, temperature: 30),
      };
      for (final MapEntry(key: reason, value: weather) in harsh.entries) {
        final results = recommend(weather);
        expect(results.first.activity.id, 'indoor', reason: reason);
        expect(results.first.reasons, contains(reason));
        expect(results.last.reasons, isNot(contains(reason)));
      }
    });

    test('흐리거나 날씨를 모르면 순위를 바꾸지 않는다', () {
      for (final weather in [
        null,
        const Weather(sky: Sky.cloudy, temperature: 15),
      ]) {
        expect(recommend(weather).map((r) => r.score).toSet(), hasLength(1));
      }
    });
  });

  group('Open-Meteo', () {
    OpenMeteoWeatherSource source(MockClientHandler handler) =>
        OpenMeteoWeatherSource(
          ApiClient(
            baseUrl: OpenMeteoWeatherSource.baseUrl,
            client: MockClient(handler),
          ),
        );

    test('대략적인 위치만 보내고 응답을 읽는다', () async {
      late Uri url;
      final weather = await source((request) async {
        url = request.url;
        return http.Response(
          jsonEncode({
            'current': {'temperature_2m': -3, 'weather_code': 73},
          }),
          200,
        );
      }).fetch((latitude: 37.56789, longitude: 126.98765));

      expect(url.queryParameters['latitude'], '37.6');
      expect(url.queryParameters['longitude'], '127.0');
      expect(weather.sky, Sky.snow);
      expect(weather.temperature, -3);
    });

    test('형식이 다르면 ApiException을 던진다', () async {
      await expectLater(
        source(
          (_) async => http.Response('{"current": {}}', 200),
        ).fetch(FakeLocationSource.here),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('WeatherController', () {
    test('권한이 없으면 묻지 않고 서울, 있으면 내 위치를 쓴다', () async {
      for (final allowed in [false, true]) {
        final fetched = <Coordinates>[];
        final controller = WeatherController(
          weather: FakeWeatherSource((at) async {
            fetched.add(at);
            return _sunny;
          }),
          location: FakeLocationSource(allowed: allowed),
        );
        await controller.start();
        expect(controller.placeName, allowed ? '내 위치' : '서울');
        expect(fetched.single == FakeLocationSource.here, allowed);
        expect(controller.current, _sunny);
      }
    });

    test('권한은 있는데 위치를 못 찾으면 서울 날씨를 보여준다', () async {
      final controller = WeatherController(
        weather: FakeWeatherSource((_) async => _sunny),
        location: FakeLocationSource(
          allowed: true,
          error: const LocationException('실패'),
        ),
      );
      await controller.start();
      expect(controller.placeName, '서울');
      expect(controller.current, _sunny);
    });

    test('늦게 도착한 이전 위치의 날씨는 버린다', () async {
      final seoul = Completer<Weather>();
      final controller = WeatherController(
        weather: FakeWeatherSource(
          (at) => at == FakeLocationSource.here
              ? Future.value(_rainy)
              : seoul.future,
        ),
        location: FakeLocationSource(),
      );
      final started = controller.start();
      await controller.useMyLocation();
      seoul.complete(_sunny);
      await started;
      expect(controller.current, _rainy);
    });

    test('30분이 지나야 다시 받고, 실패하면 이전 날씨를 유지한다', () async {
      var now = DateTime(2026);
      var count = 0;
      final controller = WeatherController(
        weather: FakeWeatherSource((_) async {
          if (++count > 1) throw const ApiException('실패');
          return _sunny;
        }),
        location: FakeLocationSource(),
        now: () => now,
      );
      await controller.start();
      now = now.add(const Duration(minutes: 29));
      await controller.refreshIfStale();
      expect(count, 1);
      now = now.add(const Duration(minutes: 1));
      await controller.refreshIfStale();
      expect(count, 2);
      expect(controller.current, _sunny);
    });
  });

  testWidgets('날씨를 눌러 내 위치로 바꾸고, 거부하면 이유를 보여준다', (tester) async {
    final location = FakeLocationSource(
      error: const LocationException('위치 권한이 꺼져 있어요.'),
    );
    final controller = WeatherController(
      weather: FakeWeatherSource(
        (at) async => at == FakeLocationSource.here ? _rainy : _sunny,
      ),
      location: location,
    );
    await controller.start();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: WeatherBadge(weather: controller)),
      ),
    );
    expect(find.text('20° 맑음'), findsOneWidget);

    await tester.tap(find.text('20° 맑음'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('내 위치 날씨로 보기'));
    await tester.pumpAndSettle();
    expect(find.text('위치 권한이 꺼져 있어요.'), findsOneWidget);
    expect(find.text('서울 · 20° 맑음'), findsOneWidget);

    location.error = null;
    await tester.tap(find.text('내 위치 날씨로 보기'));
    await tester.pumpAndSettle();
    expect(find.text('위치 권한이 꺼져 있어요.'), findsNothing);
    expect(find.text('내 위치 · 20° 비'), findsOneWidget);
  });
}
