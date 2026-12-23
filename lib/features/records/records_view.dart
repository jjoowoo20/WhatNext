import 'package:flutter/material.dart';

import '../../models/activity_record.dart';
import '../../widgets/action_message.dart';
import 'records_controller.dart';

/// 기록이 하나라도 있으면 [builder]의 내용을, 아니면 상황에 맞는 안내를 보여준다.
class RecordsView extends StatelessWidget {
  const RecordsView({super.key, required this.records, required this.builder});

  final RecordsController records;
  final Widget Function(BuildContext context, List<ActivityRecord> list)
  builder;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: records,
      builder: (context, _) {
        final list = records.records;
        final error = records.loadError;
        if (list == null) {
          return error == null
              ? const Center(child: CircularProgressIndicator())
              : ActionMessage(
                  text: error,
                  buttonLabel: '다시 시도',
                  onPressed: records.load,
                );
        }
        if (list.isEmpty) {
          return const Center(
            child: Text(
              '아직 기록이 없어요.\n추천이나 룰렛에서 "해봤어요"를 눌러 보세요.',
              textAlign: TextAlign.center,
            ),
          );
        }
        return builder(context, list);
      },
    );
  }
}
