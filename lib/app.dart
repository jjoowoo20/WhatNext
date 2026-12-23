import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_theme.dart';
import 'data/activity_repository.dart';
import 'data/location_source.dart';
import 'data/photo_source.dart';
import 'data/place_source.dart';
import 'features/auth/auth_controller.dart';
import 'features/favorites/favorites_controller.dart';
import 'features/records/records_controller.dart';
import 'features/weather/weather_controller.dart';
import 'features/shell/main_shell.dart';

class WhatNextApp extends StatelessWidget {
  const WhatNextApp({
    super.key,
    required this.auth,
    required this.records,
    required this.favorites,
    required this.weather,
    required this.places,
    required this.location,
    this.photos = const DevicePhotoSource(),
    this.activityRepository = const AssetActivityRepository(),
  });

  final AuthController auth;
  final RecordsController records;
  final FavoritesController favorites;
  final WeatherController weather;
  final PlaceSource places;
  final LocationSource location;
  final PhotoSource photos;
  final ActivityRepository activityRepository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WhatNext',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ko'),
      supportedLocales: const [Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.data,
      home: MainShell(
        auth: auth,
        records: records,
        favorites: favorites,
        weather: weather,
        places: places,
        location: location,
        photos: photos,
        activityRepository: activityRepository,
      ),
    );
  }
}
