import '../models/place.dart';
import 'api_client.dart';
import 'location_source.dart';

abstract interface class PlaceSource {
  /// 가까운 순서로 찾는다. 실패하면 [ApiException]을 던진다.
  Future<List<Place>> search(String query, Coordinates near);
}

class ApiPlaceSource implements PlaceSource {
  const ApiPlaceSource(this._api);

  final ApiClient _api;

  @override
  Future<List<Place>> search(String query, Coordinates near) async {
    final parameters = Uri(
      queryParameters: {
        'query': query,
        'latitude': '${near.latitude}',
        'longitude': '${near.longitude}',
      },
    ).query;
    final json = await _api.get('/places?$parameters');
    return (json['places'] as List)
        .map((e) => Place.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
