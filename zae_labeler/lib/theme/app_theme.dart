// lib/theme/app_theme.dart
//
// 앱 전체 테마. 색은 여기서만 정하고, 화면에서는 Theme.of(context)로 읽습니다.
// - Material 3, 시드 색 하나로 라이트/다크 ColorScheme 생성
// - 라벨링 상태(완료·경고·미완료)는 [StatusColors] 확장으로 제공
import 'package:material_ui/material_ui.dart';

class AppTheme {
  AppTheme._();

  /// 브랜드 시드 색
  static const seed = Color(0xFF3D5AFE);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      visualDensity: VisualDensity.standard,
      extensions: [brightness == Brightness.light ? StatusColors.light : StatusColors.dark],
      appBarTheme: AppBarTheme(centerTitle: false, scrolledUnderElevation: 1, backgroundColor: scheme.surface, foregroundColor: scheme.onSurface),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
      dialogTheme: DialogThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
    );
  }
}

/// 라벨링 진행 상태 색상.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  final Color complete;
  final Color warning;
  final Color incomplete;

  const StatusColors({required this.complete, required this.warning, required this.incomplete});

  static const light = StatusColors(complete: Color(0xFF2E7D32), warning: Color(0xFFEF6C00), incomplete: Color(0xFFDADCE3));
  static const dark = StatusColors(complete: Color(0xFF81C784), warning: Color(0xFFFFB74D), incomplete: Color(0xFF44464F));

  /// 테마에 확장이 없을 때(테스트 등)도 안전하게 읽습니다.
  static StatusColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<StatusColors>() ?? (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  StatusColors copyWith({Color? complete, Color? warning, Color? incomplete}) =>
      StatusColors(complete: complete ?? this.complete, warning: warning ?? this.warning, incomplete: incomplete ?? this.incomplete);

  @override
  StatusColors lerp(ThemeExtension<StatusColors>? other, double t) {
    if (other is! StatusColors) return this;
    return StatusColors(
      complete: Color.lerp(complete, other.complete, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      incomplete: Color.lerp(incomplete, other.incomplete, t)!,
    );
  }
}
