import 'package:flutter/material.dart';

import '../../data/activity_repository.dart';
import '../../data/photo_source.dart';
import '../../models/activity.dart';
import '../../widgets/panel.dart';
import '../account/change_password_screen.dart';
import '../account/delete_account_screen.dart';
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
    required this.photos,
    required this.favorites,
    required this.activityRepository,
    required this.onRecord,
    required this.onFindPlaces,
  });

  final AuthController auth;
  final RecordsController records;
  final PhotoSource photos;
  final FavoritesController favorites;
  final ActivityRepository activityRepository;
  final ValueChanged<String> onRecord;
  final ValueChanged<Activity> onFindPlaces;

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('마이')),
      body: SignedInView(
        auth: auth,
        signedOutText: '로그인하면 활동 기록과 즐겨찾기를 저장할 수 있어요.',
        builder: (context, user) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Panel(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    child: const Icon(Icons.person_rounded, size: 36),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.nickname,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          user.isDemo ? '체험 기록은 하루 뒤 사라져요.' : user.email,
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _MenuTile(
              icon: Icons.history,
              label: '내 활동 기록',
              onTap: () => _open(
                context,
                RecordsScreen(auth: auth, records: records, photos: photos),
              ),
            ),
            const SizedBox(height: 12),
            _MenuTile(
              icon: Icons.favorite_border,
              label: '즐겨찾기',
              onTap: () => _open(
                context,
                FavoritesScreen(
                  favorites: favorites,
                  activityRepository: activityRepository,
                  onRecord: onRecord,
                  onFindPlaces: onFindPlaces,
                ),
              ),
            ),
            // 체험 계정에는 비밀번호가 없다.
            if (!user.isDemo) ...[
              const SizedBox(height: 12),
              _MenuTile(
                icon: Icons.lock_outline,
                label: '비밀번호 변경',
                onTap: () => _open(context, ChangePasswordScreen(auth: auth)),
              ),
            ],
            const SizedBox(height: 12),
            _MenuTile(
              icon: Icons.logout,
              label: user.isDemo ? '체험 끝내기' : '로그아웃',
              onTap: auth.logout,
            ),
            if (!user.isDemo) ...[
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(
                      context,
                    ).colorScheme.onSurfaceVariant,
                  ),
                  onPressed: () =>
                      _open(context, DeleteAccountScreen(auth: auth)),
                  child: const Text('회원 탈퇴'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(label),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
