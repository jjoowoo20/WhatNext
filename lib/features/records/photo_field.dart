import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../data/photo_source.dart';
import 'record_photo.dart';

/// 기록에 붙일 사진을 고르고, 바꾸고, 뺀다.
class PhotoField extends StatelessWidget {
  const PhotoField({
    super.key,
    required this.source,
    required this.current,
    required this.enabled,
    required this.onPicked,
    required this.onRemoved,
  });

  final PhotoSource source;

  /// 지금 붙어 있는 사진. 없으면 null.
  final Widget? current;
  final bool enabled;
  final ValueChanged<Uint8List> onPicked;
  final VoidCallback onRemoved;

  Future<void> _pick(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final fromCamera = source.hasCamera ? await _askSource(context) : false;
    if (fromCamera == null) return;
    try {
      final bytes = await source.pick(fromCamera: fromCamera);
      if (bytes != null && context.mounted) onPicked(bytes);
    } on PhotoException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  /// 카메라면 true, 앨범이면 false, 취소하면 null.
  Future<bool?> _askSource(BuildContext context) {
    return showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('사진 찍기'),
              onTap: () => Navigator.of(context).pop(true),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('앨범에서 고르기'),
              onTap: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = this.current;
    if (current == null) {
      return OutlinedButton.icon(
        onPressed: enabled ? () => _pick(context) : null,
        icon: const Icon(Icons.add_a_photo_outlined, size: 18),
        label: const Text('사진 추가 (선택)'),
      );
    }
    return Column(
      children: [
        current,
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: enabled ? () => _pick(context) : null,
              child: const Text('사진 바꾸기'),
            ),
            TextButton(
              onPressed: enabled ? onRemoved : null,
              child: const Text('사진 빼기'),
            ),
          ],
        ),
      ],
    );
  }
}

/// 아직 올리지 않은 사진의 미리보기.
class PhotoPreview extends StatelessWidget {
  const PhotoPreview(this.bytes, {super.key});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) => PhotoFrame(child: PhotoImage(bytes));
}
