import 'dart:math';

import 'package:flutter/material.dart';

import '../../widgets/primary_button.dart';
import 'roulette_items.dart';
import 'roulette_math.dart';
import 'roulette_wheel.dart';

class RouletteScreen extends StatefulWidget {
  const RouletteScreen({
    super.key,
    required this.items,
    required this.onRecord,
    required this.placesActionFor,
  });

  final RouletteItems items;

  /// 해본 활동의 이름으로 기록 화면을 연다.
  final ValueChanged<String> onRecord;

  /// 주변 장소를 찾는 동작. 장소가 필요 없거나 직접 넣은 활동이면 null.
  final VoidCallback? Function(String name) placesActionFor;

  @override
  State<RouletteScreen> createState() => _RouletteScreenState();
}

class _RouletteScreenState extends State<RouletteScreen>
    with SingleTickerProviderStateMixin {
  final _random = Random();
  final _input = TextEditingController();
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..addStatusListener(_onStatusChanged);
  late final _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  late Animation<double> _rotation = const AlwaysStoppedAnimation(0);
  String? _winner;
  String? _inputError;

  @override
  void initState() {
    super.initState();
    widget.items.addListener(_onItemsChanged);
  }

  @override
  void dispose() {
    widget.items.removeListener(_onItemsChanged);
    _curve.dispose();
    _controller.dispose();
    _input.dispose();
    super.dispose();
  }

  /// 항목이 바뀌면 돌던 회전과 이전 결과는 의미가 없으므로 초기화한다.
  void _onItemsChanged() {
    setState(() {
      _controller.reset();
      _rotation = const AlwaysStoppedAnimation(0);
      _winner = null;
      _inputError = null;
    });
  }

  void _onStatusChanged(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    final names = widget.items.names;
    setState(() {
      _winner = names[indexAtPointer(_rotation.value, names.length)];
    });
  }

  void _spin() {
    FocusScope.of(context).unfocus();
    final current = _rotation.value;
    final target = randomLanding(
      current: current,
      count: widget.items.names.length,
      random: _random,
    );
    setState(() {
      _winner = null;
      _rotation = Tween(begin: current, end: target).animate(_curve);
      _controller.forward(from: 0);
    });
  }

  void _add() {
    final error = widget.items.add(_input.text);
    if (error == null) {
      _input.clear();
    } else {
      setState(() => _inputError = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final names = widget.items.names;
    final winner = _winner;
    final findPlaces = winner == null ? null : widget.placesActionFor(winner);
    final spinning = _controller.isAnimating;
    final canSpin = names.length >= RouletteItems.minCount && !spinning;
    return Scaffold(
      appBar: AppBar(title: const Text('룰렛')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: RouletteWheel(names: names, rotation: _rotation),
              ),
            ),
            const SizedBox(height: 16),
            _ResultText(
              winner: winner,
              hint: spinning
                  ? '두구두구…'
                  : names.length < RouletteItems.minCount
                  ? '항목을 ${RouletteItems.minCount}개 이상 넣어 주세요.'
                  : '룰렛을 돌려 보세요!',
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              onPressed: canSpin ? _spin : null,
              label: winner == null ? '돌리기' : '다시 뽑기',
            ),
            if (winner != null) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (findPlaces != null)
                    TextButton.icon(
                      onPressed: findPlaces,
                      icon: const Icon(Icons.place_outlined),
                      label: const Text('주변에서 찾기'),
                    ),
                  TextButton(
                    onPressed: () => widget.onRecord(winner),
                    child: const Text('해봤어요'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            TextField(
              controller: _input,
              enabled: !spinning,
              maxLength: 15,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _add(),
              decoration: InputDecoration(
                labelText: '직접 추가',
                hintText: '예: 떡볶이 먹기',
                counterText: '',
                errorText: _inputError,
                suffixIcon: IconButton(
                  tooltip: '추가',
                  onPressed: spinning ? null : _add,
                  icon: const Icon(Icons.add),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final name in names)
                  InputChip(
                    label: Text(name, overflow: TextOverflow.visible),
                    isEnabled: !spinning,
                    deleteButtonTooltipMessage: '삭제',
                    onDeleted: () => widget.items.remove(name),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultText extends StatelessWidget {
  const _ResultText({required this.winner, required this.hint});

  final String? winner;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final winner = this.winner;
    return SizedBox(
      // 결과가 나와도 아래 버튼이 움직이지 않도록 높이를 고정한다.
      height: 48,
      child: Center(
        child: winner == null
            ? Text(hint, style: theme.textTheme.bodyLarge)
            : Semantics(
                liveRegion: true,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$winner 당첨!',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
