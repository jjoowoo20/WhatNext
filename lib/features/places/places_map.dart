import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/location_source.dart';
import '../../models/place.dart';

/// 기준 위치와 장소들을 표시하는 OpenStreetMap 지도.
class PlacesMap extends StatefulWidget {
  const PlacesMap({
    super.key,
    required this.center,
    required this.places,
    required this.selected,
    required this.onSelected,
  });

  final Coordinates center;
  final List<Place> places;

  /// 강조할 장소의 순번. 없으면 null.
  final int? selected;
  final ValueChanged<int> onSelected;

  @override
  State<PlacesMap> createState() => _PlacesMapState();
}

class _PlacesMapState extends State<PlacesMap> {
  final _controller = MapController();

  late final _center = LatLng(widget.center.latitude, widget.center.longitude);
  late final _points = [
    for (final p in widget.places) LatLng(p.latitude, p.longitude),
  ];

  @override
  void didUpdateWidget(PlacesMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final selected = widget.selected;
    if (selected != null && selected != oldWidget.selected) {
      _controller.move(_points[selected], _controller.camera.zoom);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Marker _placeMarker(int index, ColorScheme colors) {
    final selected = index == widget.selected;
    return Marker(
      point: _points[index],
      width: 48,
      height: 48,
      // 핀의 뾰족한 끝이 장소를 가리키게 한다.
      alignment: Alignment.topCenter,
      child: Semantics(
        button: true,
        label: widget.places[index].name,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => widget.onSelected(index),
          child: Icon(
            Icons.location_on,
            size: selected ? 48 : 36,
            color: selected ? Colors.white : colors.primary,
            shadows: const [Shadow(blurRadius: 6)],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final selected = widget.selected;
    return FlutterMap(
      mapController: _controller,
      options: MapOptions(
        backgroundColor: colors.surfaceContainerHigh,
        initialCameraFit: CameraFit.coordinates(
          coordinates: [_center, ..._points],
          padding: const EdgeInsets.all(48),
          maxZoom: 16,
        ),
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.whatnext.whatnext',
          maxNativeZoom: 19,
          tileBuilder: darkModeTileBuilder,
        ),
        MarkerLayer(
          markers: [
            Marker(
              point: _center,
              width: 20,
              height: 20,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF6FB6FF),
                  border: Border.all(color: Colors.white, width: 3),
                ),
              ),
            ),
            for (var i = 0; i < _points.length; i++)
              if (i != selected) _placeMarker(i, colors),
            // 겹쳐도 고른 장소가 맨 위에 보이게 마지막에 그린다.
            if (selected != null) _placeMarker(selected, colors),
          ],
        ),
        const _MapCredit(),
      ],
    );
  }
}

/// OpenStreetMap 지도를 쓰려면 항상 보여야 하는 출처와 저작권 링크.
class _MapCredit extends StatelessWidget {
  const _MapCredit();

  static final _copyright = Uri.https('www.openstreetmap.org', 'copyright');

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomRight,
      child: GestureDetector(
        onTap: () =>
            launchUrl(_copyright, mode: LaunchMode.externalApplication),
        child: Container(
          color: const Color(0xCC1F1D2B),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          child: const Text(
            '© OpenStreetMap contributors',
            style: TextStyle(fontSize: 11),
          ),
        ),
      ),
    );
  }
}
