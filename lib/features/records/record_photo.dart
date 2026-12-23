import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../models/activity_record.dart';
import 'records_controller.dart';

/// 서버에 저장된 기록의 사진. 사진이 있는 기록에만 쓴다.
class RecordPhoto extends StatefulWidget {
  const RecordPhoto({super.key, required this.records, required this.record});

  final RecordsController records;
  final ActivityRecord record;

  @override
  State<RecordPhoto> createState() => _RecordPhotoState();
}

class _RecordPhotoState extends State<RecordPhoto> {
  late Future<Uint8List> _photo = widget.records.loadPhoto(widget.record);

  @override
  void didUpdateWidget(RecordPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.record.photoVersion != widget.record.photoVersion) {
      _photo = widget.records.loadPhoto(widget.record);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _photo,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (snapshot.hasError) {
          return const PhotoFrame(child: Center(child: Text('사진을 불러오지 못했어요.')));
        }
        if (bytes == null) {
          return const PhotoFrame(
            child: Center(child: CircularProgressIndicator()),
          );
        }
        return PhotoFrame(child: PhotoImage(bytes));
      },
    );
  }
}

class PhotoImage extends StatelessWidget {
  const PhotoImage(this.bytes, {super.key});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    return Image.memory(
      bytes,
      fit: BoxFit.cover,
      semanticLabel: '활동 사진',
      errorBuilder: (_, _, _) => const Center(child: Text('볼 수 없는 사진이에요.')),
    );
  }
}

/// 사진이 뜨기 전후로 화면이 밀리지 않도록 크기를 고정한다.
class PhotoFrame extends StatelessWidget {
  const PhotoFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: child,
        ),
      ),
    );
  }
}
