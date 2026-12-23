import 'package:flutter/material.dart';

import '../../data/location_source.dart';
import '../../models/weather.dart';
import '../../widgets/primary_button.dart';
import 'weather_controller.dart';

IconData _icon(Sky sky) => switch (sky) {
  Sky.clear => Icons.wb_sunny_rounded,
  Sky.cloudy => Icons.cloud_rounded,
  Sky.rain => Icons.umbrella_rounded,
  Sky.snow => Icons.ac_unit_rounded,
};

String _temperature(Weather weather) {
  // -0.4도가 "-0°"로 보이지 않게 정수로 바꾼 뒤 표시한다.
  return '${weather.temperature.round()}°';
}

/// 홈 오른쪽 위의 작은 날씨. 누르면 자세한 내용과 위치 설정이 열린다.
class WeatherBadge extends StatefulWidget {
  const WeatherBadge({super.key, required this.weather});

  final WeatherController weather;

  @override
  State<WeatherBadge> createState() => _WeatherBadgeState();
}

class _WeatherBadgeState extends State<WeatherBadge> {
  late final _lifecycle = AppLifecycleListener(
    onResume: widget.weather.refreshIfStale,
  );

  @override
  void initState() {
    super.initState();
    // late 필드라 한 번 읽어야 등록된다.
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _openSheet() {
    widget.weather.refreshIfStale();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _WeatherSheet(widget.weather),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ListenableBuilder(
      listenable: widget.weather,
      builder: (context, _) {
        final current = widget.weather.current;
        return Material(
          color: colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _openSheet,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    current == null
                        ? Icons.thermostat_rounded
                        : _icon(current.sky),
                    color: colors.primary,
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        current == null
                            ? '날씨'
                            : '${_temperature(current)} ${current.sky.label}',
                        style: theme.textTheme.labelLarge,
                      ),
                      Text(
                        widget.weather.placeName,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WeatherSheet extends StatefulWidget {
  const _WeatherSheet(this.weather);

  final WeatherController weather;

  @override
  State<_WeatherSheet> createState() => _WeatherSheetState();
}

class _WeatherSheetState extends State<_WeatherSheet> {
  bool _locating = false;
  String? _error;

  Future<void> _useMyLocation() async {
    setState(() {
      _locating = true;
      _error = null;
    });
    String? error;
    try {
      await widget.weather.useMyLocation();
    } on LocationException catch (e) {
      error = e.message;
    }
    if (!mounted) return;
    setState(() {
      _locating = false;
      _error = error;
    });
  }

  static String _advice(Weather weather) {
    if (weather.sky == Sky.rain) return '비가 와서 실내 활동을 먼저 추천해요.';
    if (weather.sky == Sky.snow) return '눈이 와서 실내 활동을 먼저 추천해요.';
    if (weather.isCold) return '추워서 실내 활동을 먼저 추천해요.';
    if (weather.isHot) return '더워서 실내 활동을 먼저 추천해요.';
    if (weather.sky == Sky.clear) return '날이 좋아서 야외 활동을 먼저 추천해요.';
    return '실내, 야외 모두 괜찮은 날씨예요.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: ListenableBuilder(
          listenable: widget.weather,
          builder: (context, _) {
            final current = widget.weather.current;
            final error = _error;
            return Column(
              children: [
                if (current == null)
                  const Text('날씨를 아직 불러오지 못했어요.')
                else ...[
                  Icon(_icon(current.sky), size: 56, color: colors.primary),
                  const SizedBox(height: 8),
                  Text(
                    '${widget.weather.placeName} · ${_temperature(current)} '
                    '${current.sky.label}',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(_advice(current), textAlign: TextAlign.center),
                ],
                const SizedBox(height: 24),
                PrimaryButton(
                  icon: Icons.my_location_rounded,
                  label: _locating
                      ? '위치 찾는 중…'
                      : widget.weather.usesMyLocation
                      ? '내 위치 다시 찾기'
                      : '내 위치 날씨로 보기',
                  onPressed: _locating ? null : _useMyLocation,
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(error, style: TextStyle(color: colors.error)),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  '약 10km 단위의 대략적인 위치만 날씨 서비스에 보내요.\n'
                  '날씨 제공: Open-Meteo.com (CC BY 4.0)',
                  textAlign: TextAlign.center,
                  style: muted,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
