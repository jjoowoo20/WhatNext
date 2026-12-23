import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/formatters.dart';
import '../../data/api_client.dart';
import '../../data/location_source.dart';
import '../../data/place_source.dart';
import '../../models/activity.dart';
import '../../models/place.dart';
import '../../widgets/activity_emblem.dart';
import '../../widgets/panel.dart';
import '../../widgets/primary_button.dart';
import 'places_map.dart';

typedef _Found = ({Coordinates center, List<Place> places});

/// 활동을 할 수 있는 가까운 장소를 지도와 목록으로 보여준다.
class PlacesScreen extends StatefulWidget {
  const PlacesScreen({
    super.key,
    required this.activity,
    required this.keyword,
    required this.places,
    required this.location,
  });

  final Activity activity;
  final String keyword;
  final PlaceSource places;
  final LocationSource location;

  @override
  State<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends State<PlacesScreen> {
  late Future<_Found> _found = _search(widget.location.current(precise: true));

  Future<_Found> _search(Future<Coordinates> location) async {
    final center = await location;
    return (
      center: center,
      places: await widget.places.search(widget.keyword, center),
    );
  }

  void _useMyLocation() => setState(() {
    _found = _search(widget.location.current(precise: true));
  });

  void _useSeoul() => setState(() {
    _found = _search(Future.value(seoulCityHall));
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('주변 ${widget.keyword}')),
      body: FutureBuilder(
        future: _found,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final found = snapshot.data;
          if (found == null) return _buildError(snapshot.error);
          if (found.places.isEmpty) {
            return _Notice(
              text: '5km 안에서 ${widget.keyword}을(를) 찾지 못했어요.',
              onRetry: _useMyLocation,
            );
          }
          return _PlacesBody(
            // 다시 찾으면 선택과 지도 위치를 처음 상태로 돌린다.
            key: ObjectKey(found),
            activityId: widget.activity.id,
            center: found.center,
            places: found.places,
          );
        },
      ),
    );
  }

  Widget _buildError(Object? error) => switch (error) {
    LocationException(:final message) => _Notice(
      text: message,
      onRetry: _useMyLocation,
      onUseSeoul: _useSeoul,
    ),
    ApiException(:final message) => _Notice(
      text: message,
      onRetry: _useMyLocation,
    ),
    _ => _Notice(text: '장소를 불러오지 못했어요.', onRetry: _useMyLocation),
  };
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.onRetry, this.onUseSeoul});

  final String text;
  final VoidCallback onRetry;
  final VoidCallback? onUseSeoul;

  @override
  Widget build(BuildContext context) {
    final onUseSeoul = this.onUseSeoul;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            PrimaryButton(
              icon: Icons.my_location_rounded,
              label: '내 위치에서 다시 찾기',
              onPressed: onRetry,
            ),
            if (onUseSeoul != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: onUseSeoul,
                child: const Text('서울시청 주변으로 보기'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PlacesBody extends StatefulWidget {
  const _PlacesBody({
    super.key,
    required this.activityId,
    required this.center,
    required this.places,
  });

  final String activityId;
  final Coordinates center;
  final List<Place> places;

  @override
  State<_PlacesBody> createState() => _PlacesBodyState();
}

class _PlacesBodyState extends State<_PlacesBody> {
  late final _tileKeys = [for (final _ in widget.places) GlobalKey()];
  int? _selected;

  void _selectFromMap(int index) {
    setState(() => _selected = index);
    final tile = _tileKeys[index].currentContext;
    if (tile != null) {
      Scrollable.ensureVisible(
        tile,
        alignment: 0.1,
        duration: const Duration(milliseconds: 300),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          flex: 2,
          child: PlacesMap(
            center: widget.center,
            places: widget.places,
            selected: _selected,
            onSelected: _selectFromMap,
          ),
        ),
        Expanded(
          flex: 3,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                for (final (i, place) in widget.places.indexed)
                  Padding(
                    key: _tileKeys[i],
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _PlaceTile(
                      place: place,
                      activityId: widget.activityId,
                      selected: i == _selected,
                      onTap: () => setState(() => _selected = i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PlaceTile extends StatelessWidget {
  const _PlaceTile({
    required this.place,
    required this.activityId,
    required this.selected,
    required this.onTap,
  });

  final Place place;
  final String activityId;
  final bool selected;
  final VoidCallback onTap;

  Future<void> _openDetail(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await launchUrl(
        place.detailUrl,
        mode: LaunchMode.externalApplication,
      );
    } on Exception {
      // 아래에서 열지 못했다고 알린다.
    }
    if (!opened) {
      messenger.showSnackBar(const SnackBar(content: Text('카카오맵을 열지 못했어요.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Panel(
      padding: EdgeInsets.zero,
      child: ListTile(
        onTap: onTap,
        selected: selected,
        selectedTileColor: colors.primaryContainer,
        contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        leading: ActivityEmblem(activityId: activityId, size: 44),
        title: Text(place.name),
        subtitle: Text(
          [
            '${formatDistance(place.distanceMeters)} · ${place.address}',
            if (place.phone.isNotEmpty) place.phone,
          ].join('\n'),
        ),
        trailing: IconButton(
          tooltip: '카카오맵에서 보기',
          onPressed: () => _openDetail(context),
          icon: const Icon(Icons.open_in_new_rounded),
        ),
      ),
    );
  }
}
