import 'package:flutter/material.dart';

import '../../data/activity_repository.dart';
import '../auth/auth_controller.dart';
import '../auth/signed_in_view.dart';
import '../favorites/favorites_controller.dart';
import '../favorites/favorites_screen.dart';
import '../records/records_controller.dart';
import '../records/records_screen.dart';

class MyScreen extends StatelessWidget {
  const MyScreen({
    super.key,
    required this.auth,
    required this.records,
    required this.favorites,
    required this.activityRepository,
  });

  final AuthController auth;
  final RecordsController records;
  final FavoritesController favorites;
  final ActivityRepository activityRepository;

  void _openRecords(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RecordsScreen(auth: auth, records: records),
      ),
    );
  }

  void _openFavorites(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FavoritesScreen(
          favorites: favorites,
          activityRepository: activityRepository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('마이')),
      body: SignedInView(
        auth: auth,
        signedOutText: '로그인하면 활동 기록과 즐겨찾기를 저장할 수 있어요.',
        builder: (context, user) => ListView(
          children: [
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(user.nickname),
              subtitle: Text(user.email),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.history),
              title: const Text('내 활동 기록'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openRecords(context),
            ),
            ListTile(
              leading: const Icon(Icons.favorite_border),
              title: const Text('즐겨찾기'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openFavorites(context),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('로그아웃'),
              onTap: auth.logout,
            ),
          ],
        ),
      ),
    );
  }
}
