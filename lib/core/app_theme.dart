import 'package:flutter/material.dart';

/// 남색 바탕에 산호색을 포인트로 쓰는 어두운 테마. 앱 전체가 이 테마 하나만 쓴다.
abstract final class AppTheme {
  static const _background = Color(0xFF252836);
  static const _card = Color(0xFF1F1D2B);
  static const _field = Color(0xFF2D303E);
  static const _coral = Color(0xFFEA7C69);
  static const _muted = Color(0xFFABBBC2);
  static const _line = Color(0xFF393C49);
  static const _outline = Color(0xFF5A5E70);

  static final _radius = BorderRadius.circular(12);

  static final data = _build();

  static ThemeData _build() {
    const colors = ColorScheme.dark(
      primary: _coral,
      onPrimary: _card,
      primaryContainer: Color(0xFF4A3540),
      onPrimaryContainer: Color(0xFFFFD9D1),
      secondary: _coral,
      onSecondary: _card,
      secondaryContainer: _coral,
      onSecondaryContainer: _card,
      error: Color(0xFFFF7CA3),
      onError: _card,
      surface: _background,
      onSurface: Colors.white,
      onSurfaceVariant: _muted,
      surfaceContainerLowest: _card,
      surfaceContainerLow: _card,
      surfaceContainer: _card,
      surfaceContainerHigh: _card,
      surfaceContainerHighest: _field,
      outline: _outline,
      outlineVariant: _line,
      inverseSurface: Colors.white,
      onInverseSurface: _card,
    );
    // 웹은 기본 한글 글꼴을 인터넷에서 받으므로, 느리거나 끊겨도 보이게 앱에 넣어 둔다.
    final base = ThemeData(colorScheme: colors, fontFamily: 'Pretendard');
    final text = base.textTheme;
    final fieldBorder = OutlineInputBorder(
      borderRadius: _radius,
      borderSide: const BorderSide(color: _outline),
    );
    return base.copyWith(
      textTheme: text.copyWith(
        headlineSmall: text.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: _background,
        scrolledUnderElevation: 0,
        // 여기의 글자 크기는 테마에서 채워지지 않아 직접 정한다.
        titleTextStyle: text.titleLarge?.copyWith(
          fontSize: 22,
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: _card,
        indicatorColor: _coral,
        indicatorShape: RoundedRectangleBorder(borderRadius: _radius),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? _card : _coral,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium?.copyWith(
            fontSize: 12,
            color: states.contains(WidgetState.selected)
                ? Colors.white
                : _muted,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _field,
        border: fieldBorder,
        enabledBorder: fieldBorder,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: _card,
        side: const BorderSide(color: _line),
        shape: RoundedRectangleBorder(borderRadius: _radius),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: _radius),
          textStyle: text.titleSmall?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _coral,
          side: const BorderSide(color: _outline),
          shape: RoundedRectangleBorder(borderRadius: _radius),
        ),
      ),
    );
  }
}
