import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:whatnext/app.dart';
import 'package:whatnext/data/api_client.dart';
import 'package:whatnext/data/location_source.dart';
import 'package:whatnext/data/place_source.dart';
import 'package:whatnext/features/places/places_map.dart';
import 'package:whatnext/features/places/places_screen.dart';
import 'package:whatnext/models/activity.dart';
import 'package:whatnext/models/place.dart';

import 'support/fake_auth.dart';

const _karaoke = Activity(
  id: 'karaoke',
  name: '노래방 가기',
  estimatedCost: 5000,
  durationMinutes: 60,
  companions: {Companion.friends},
  moods: {Mood.bored},
  isIndoor: true,
  placeKeyword: '노래방',
);

Place _place(String id, String name, int distance) => Place(
  id: id,
  name: name,
  address: '부산 연제구',
  phone: '',
  latitude: 35.18 + distance / 100000,
  longitude: 129.08,
  distanceMeters: distance,
);

void main() {
  Future<void> pumpPlaces(
    WidgetTester tester, {
    required PlaceSource places,
    LocationSource? location,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PlacesScreen(
          activity: _karaoke,
          keyword: '노래방',
          places: places,
          location: location ?? FakeLocationSource(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('검색어와 위치를 서버에 보내고 응답을 읽는다', () async {
    late Uri url;
    final source = ApiPlaceSource(
      ApiClient(
        baseUrl: 'http://test',
        client: MockClient((request) async {
          url = request.url;
          return http.Response(
            '{"places": [{"id": "7", "name": "A", "address": "B", "phone": "",'
            ' "latitude": 35, "longitude": 129.5, "distanceMeters": 350}]}',
            200,
          );
        }),
      ),
    );
    final places = await source.search('PC방 & 카페', FakeLocationSource.here);

    expect(url.queryParameters, {
      'query': 'PC방 & 카페',
      'latitude': '35.18',
      'longitude': '129.08',
    });
    expect(places.single.distanceMeters, 350);
    expect('${places.single.detailUrl}', 'https://place.map.kakao.com/7');
  });

  testWidgets('목록에서 고르면 지도에서도 강조한다', (tester) async {
    await pumpPlaces(
      tester,
      places: FakePlaceSource((query, near) async {
        expect(query, '노래방');
        expect(near, FakeLocationSource.here);
        return [_place('1', '가까운 곳', 120), _place('2', '먼 곳', 1500)];
      }),
    );
    expect(find.textContaining('120m'), findsOneWidget);
    expect(find.textContaining('1.5km'), findsOneWidget);

    await tester.tap(find.text('먼 곳'));
    await tester.pumpAndSettle();
    expect(tester.widget<PlacesMap>(find.byType(PlacesMap)).selected, 1);
  });

  testWidgets('위치를 거부해도 서울시청 주변을 볼 수 있다', (tester) async {
    await pumpPlaces(
      tester,
      location: FakeLocationSource(
        error: const LocationException('위치 권한이 꺼져 있어요.'),
      ),
      places: FakePlaceSource((_, near) async {
        expect(near, seoulCityHall);
        return [_place('1', '시청 노래방', 100)];
      }),
    );
    expect(find.text('위치 권한이 꺼져 있어요.'), findsOneWidget);

    await tester.tap(find.text('서울시청 주변으로 보기'));
    await tester.pumpAndSettle();
    expect(find.text('시청 노래방'), findsOneWidget);
  });

  testWidgets('서버 오류를 보여주고 다시 찾을 수 있다', (tester) async {
    var fail = true;
    await pumpPlaces(
      tester,
      places: FakePlaceSource((_, _) async {
        if (fail) throw const ApiException('장소 검색 키가 아직 설정되지 않았어요.');
        return const [];
      }),
    );
    expect(find.text('장소 검색 키가 아직 설정되지 않았어요.'), findsOneWidget);
    expect(find.text('서울시청 주변으로 보기'), findsNothing);

    fail = false;
    await tester.tap(find.text('내 위치에서 다시 찾기'));
    await tester.pumpAndSettle();
    expect(find.textContaining('찾지 못했어요'), findsOneWidget);
  });

  testWidgets('추천 결과에서 주변 장소로 이어진다', (tester) async {
    final auth = signedOutAuth();
    await tester.pumpWidget(
      WhatNextApp(
        auth: auth,
        records: fakeRecords(auth),
        favorites: fakeFavorites(auth),
        weather: unknownWeather(),
        places: FakePlaceSource(
          (query, _) async => [_place('1', '$query 1호', 50)],
        ),
        location: FakeLocationSource(),
      ),
    );
    for (final label in ['1시간', '1만 원', '친구랑', '활동적', '추천 받기']) {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byTooltip('주변에서 찾기').first);
    await tester.pumpAndSettle();
    expect(find.text('주변 농구장'), findsOneWidget);
    expect(find.text('농구장 1호'), findsOneWidget);
  });
}
