import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../models/activity_record.dart';
import '../auth/auth_controller.dart';
import 'record_form_screen.dart';
import 'records_controller.dart';
import 'records_view.dart';
import 'star_rating.dart';

class RecordsScreen extends StatelessWidget {
  const RecordsScreen({super.key, required this.auth, required this.records});

  final AuthController auth;
  final RecordsController records;

  void _edit(BuildContext context, ActivityRecord record) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            RecordFormScreen.edit(auth: auth, records: records, record: record),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('내 활동 기록')),
      body: RecordsView(
        records: records,
        builder: (context, list) => ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: list.length,
          separatorBuilder: (_, _) => const Divider(),
          itemBuilder: (context, i) =>
              _RecordTile(list[i], onTap: () => _edit(context, list[i])),
        ),
      ),
    );
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile(this.record, {required this.onTap});

  final ActivityRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final review = record.review;
    return ListTile(
      onTap: onTap,
      title: Row(
        children: [
          Expanded(child: Text(record.activityName)),
          StarRatingDisplay(review.rating),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(
            '${formatDate(review.doneOn)} · '
            '${formatMinutes(review.durationMinutes)} · '
            '${formatWon(review.cost)}',
          ),
          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(review.comment),
          ],
        ],
      ),
    );
  }
}
