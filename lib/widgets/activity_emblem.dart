import 'package:flutter/material.dart';

abstract final class _Hue {
  static const coral = Color(0xFFFF8A6B);
  static const yellow = Color(0xFFFFC75F);
  static const mint = Color(0xFF5FD3A8);
  static const blue = Color(0xFF6FB6FF);
  static const violet = Color(0xFFB495FF);
  static const pink = Color(0xFFFF93B8);
}

const _visuals = <String, (IconData, Color)>{
  'bowling': (Icons.emoji_events_rounded, _Hue.blue),
  'karaoke': (Icons.mic_rounded, _Hue.pink),
  'pc_cafe': (Icons.computer_rounded, _Hue.violet),
  'cafe': (Icons.local_cafe_rounded, _Hue.yellow),
  'movie': (Icons.movie_rounded, _Hue.coral),
  'board_game': (Icons.extension_rounded, _Hue.mint),
  'comic_cafe': (Icons.auto_stories_rounded, _Hue.yellow),
  'billiards': (Icons.adjust_rounded, _Hue.mint),
  'arcade': (Icons.sports_esports_rounded, _Hue.violet),
  'escape_room': (Icons.key_rounded, _Hue.coral),
  'indoor_climbing': (Icons.landscape_rounded, _Hue.blue),
  'photo_booth': (Icons.photo_camera_rounded, _Hue.pink),
  'library': (Icons.local_library_rounded, _Hue.blue),
  'bookstore': (Icons.menu_book_rounded, _Hue.mint),
  'basketball': (Icons.sports_basketball_rounded, _Hue.coral),
  'badminton': (Icons.sports_tennis_rounded, _Hue.yellow),
  'walk': (Icons.directions_walk_rounded, _Hue.mint),
  'running': (Icons.directions_run_rounded, _Hue.blue),
  'bike': (Icons.directions_bike_rounded, _Hue.violet),
  'picnic': (Icons.park_rounded, _Hue.mint),
  'market': (Icons.storefront_rounded, _Hue.coral),
  'hiking': (Icons.hiking_rounded, _Hue.yellow),
  'street_food': (Icons.ramen_dining_rounded, _Hue.pink),
  'photo_walk': (Icons.photo_camera_back_rounded, _Hue.blue),
  'home_movie': (Icons.tv_rounded, _Hue.violet),
  'nap': (Icons.bedtime_rounded, _Hue.blue),
  'music': (Icons.headphones_rounded, _Hue.pink),
  'stretching': (Icons.self_improvement_rounded, _Hue.mint),
  'baking': (Icons.soup_kitchen_rounded, _Hue.yellow),
  'drawing': (Icons.palette_rounded, _Hue.coral),
};

/// 활동을 나타내는 둥근 그림. 앱에 없는 활동이면 별을 보여준다.
class ActivityEmblem extends StatelessWidget {
  const ActivityEmblem({super.key, required this.activityId, this.size = 84});

  final String? activityId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (icon, color) =
        _visuals[activityId] ?? (Icons.star_rounded, _Hue.yellow);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.4, -0.5),
          radius: 1.1,
          colors: [Color.lerp(color, Colors.white, 0.35)!, color],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.85),
          width: size * 0.04,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Icon(icon, size: size * 0.5, color: const Color(0xFF1F1D2B)),
    );
  }
}
