import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/formatters.dart';
import '../../data/api_client.dart';
import '../../models/activity.dart';
import '../../models/activity_record.dart';
import '../auth/auth_controller.dart';
import '../auth/auth_screen.dart';
import 'records_controller.dart';
import 'star_rating.dart';

/// 활동 기록을 새로 쓰거나 고친다.
class RecordFormScreen extends StatefulWidget {
  /// 새 기록. 앱에 있는 활동이면 예상 시간과 비용을 미리 채운다.
  const RecordFormScreen.create({
    super.key,
    required this.auth,
    required this.records,
    required this.activityName,
    this.activity,
  }) : record = null;

  RecordFormScreen.edit({
    super.key,
    required this.auth,
    required this.records,
    required ActivityRecord this.record,
  }) : activityName = record.activityName,
       activity = null;

  final AuthController auth;
  final RecordsController records;
  final String activityName;
  final Activity? activity;

  /// 고칠 기록. 새 기록이면 null.
  final ActivityRecord? record;

  @override
  State<RecordFormScreen> createState() => _RecordFormScreenState();
}

class _RecordFormScreenState extends State<RecordFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final Review? _initial = widget.record?.review;
  late final _duration = TextEditingController(
    text: (_initial?.durationMinutes ?? widget.activity?.durationMinutes)
        ?.toString(),
  );
  late final _cost = TextEditingController(
    text: (_initial?.cost ?? widget.activity?.estimatedCost)?.toString(),
  );
  late final _comment = TextEditingController(text: _initial?.comment);
  late int _rating = _initial?.rating ?? 0;
  late DateTime _doneOn =
      _initial?.doneOn ?? DateUtils.dateOnly(DateTime.now());

  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _duration.dispose();
    _cost.dispose();
    _comment.dispose();
    super.dispose();
  }

  /// 서버 작업을 하고, 성공하면 [doneMessage]를 보여주며 화면을 닫는다.
  Future<void> _run(Future<void> Function() action, String doneMessage) async {
    if (widget.auth.status != AuthStatus.signedIn) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => AuthScreen(auth: widget.auth)),
      );
      if (!mounted || widget.auth.status != AuthStatus.signedIn) return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(doneMessage)));
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  Future<void> _save() async {
    final valid = _formKey.currentState!.validate();
    if (_rating == 0) {
      setState(() => _error = '별점을 골라 주세요.');
      return;
    }
    if (!valid) return;

    final review = Review(
      rating: _rating,
      comment: _comment.text.trim(),
      durationMinutes: int.parse(_duration.text),
      cost: int.parse(_cost.text),
      doneOn: _doneOn,
    );
    final record = widget.record;
    await _run(
      () => record == null
          ? widget.records.create(
              activityId: widget.activity?.id,
              activityName: widget.activityName,
              review: review,
            )
          : widget.records.update(record, review),
      record == null ? '기록했어요.' : '수정했어요.',
    );
  }

  Future<void> _delete(ActivityRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('기록을 삭제할까요?'),
        content: const Text('삭제한 기록은 되돌릴 수 없어요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() => widget.records.delete(record), '삭제했어요.');
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _doneOn,
      firstDate: DateTime(2000),
      // 다른 시간대에서 남긴 기록이 오늘보다 뒤일 수도 있다.
      lastDate: DateTime.now().isAfter(_doneOn) ? DateTime.now() : _doneOn,
    );
    if (picked != null && mounted) setState(() => _doneOn = picked);
  }

  String? _validateNumber(String? text, int min, int max, String message) {
    final value = int.tryParse(text ?? '');
    return value != null && value >= min && value <= max ? null : message;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final record = widget.record;
    final error = _error;
    return Scaffold(
      appBar: AppBar(
        title: Text(record == null ? '활동 기록하기' : '기록 수정'),
        actions: [
          if (record != null)
            IconButton(
              tooltip: '삭제',
              onPressed: _busy ? null : () => _delete(record),
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.activityName,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Center(
                  child: StarRatingInput(
                    rating: _rating,
                    onChanged: _busy
                        ? null
                        : (rating) => setState(() {
                            _rating = rating;
                            _error = null;
                          }),
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text(formatDate(_doneOn)),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _NumberField(
                        controller: _duration,
                        enabled: !_busy,
                        label: '소요 시간',
                        unit: '분',
                        validator: (v) =>
                            _validateNumber(v, 1, 1440, '1~1440분'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _NumberField(
                        controller: _cost,
                        enabled: !_busy,
                        label: '지출 금액',
                        unit: '원',
                        validator: (v) =>
                            _validateNumber(v, 0, 10000000, '무료면 0원'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _comment,
                  enabled: !_busy,
                  maxLength: 200,
                  minLines: 3,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: '한 줄 후기 (선택)',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: _busy ? null : _save,
                    child: Text(_busy ? '잠시만요…' : '저장'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.enabled,
    required this.label,
    required this.unit,
    required this.validator,
  });

  final TextEditingController controller;
  final bool enabled;
  final String label;
  final String unit;
  final FormFieldValidator<String> validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      validator: validator,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: label,
        suffixText: unit,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
