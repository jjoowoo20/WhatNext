import 'package:flutter/material.dart';

import '../../data/api_client.dart';
import '../auth/ensure_signed_in.dart';
import 'favorites_controller.dart';

class FavoriteButton extends StatefulWidget {
  const FavoriteButton({
    super.key,
    required this.favorites,
    required this.activityId,
  });

  final FavoritesController favorites;
  final String activityId;

  @override
  State<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<FavoriteButton> {
  /// 연달아 누르면 요청 순서가 뒤바뀔 수 있어, 끝날 때까지 다시 누르지 못하게 한다.
  bool _busy = false;

  Future<void> _toggle(bool favorite) async {
    // 즐겨찾기 목록에서는 누르는 즉시 이 버튼이 사라지므로 미리 구해 둔다.
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      if (!await ensureSignedIn(context, widget.favorites.auth)) return;
      await widget.favorites.setFavorite(widget.activityId, favorite);
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.favorites,
      builder: (context, _) {
        final favorite = widget.favorites.contains(widget.activityId);
        final colors = Theme.of(context).colorScheme;
        final color = favorite ? colors.primary : colors.onSurfaceVariant;
        return IconButton(
          tooltip: favorite ? '즐겨찾기 해제' : '즐겨찾기 추가',
          color: color,
          disabledColor: color,
          onPressed: _busy ? null : () => _toggle(!favorite),
          icon: Icon(favorite ? Icons.favorite : Icons.favorite_border),
        );
      },
    );
  }
}
