// lib/theme/app_theme.dart
//
// 앱 전체 테마. 색은 여기서만 정하고, 화면에서는 Theme.of(context)로 읽습니다.
// - Material 3, 시드 색 하나로 라이트/다크 ColorScheme 생성
// - 라벨링 상태(완료·경고·미완료)는 [StatusColors] 확장으로 제공
import 'package:material_ui/material_ui.dart';

class AppTheme {
  AppTheme._();

  /// 브랜드 시드 색(인디고)
  static const seed = Color(0xFF4F46E5);

  /// 모서리 반경
  static const radiusSm = 8.0;
  static const radiusMd = 10.0;
  static const radiusLg = 14.0;
  static const radiusXl = 20.0;

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  /// 시드 색에서 만든 색에, 표면은 색이 섞이지 않은 회색 단계로 바꿔 깔끔하게 합니다.
  static ColorScheme _scheme(Brightness b) {
    final base = ColorScheme.fromSeed(seedColor: seed, brightness: b);
    if (b == Brightness.light) {
      return base.copyWith(
        primary: const Color(0xFF4F46E5),
        onPrimary: Colors.white,
        primaryContainer: const Color(0xFFE9E8FD),
        onPrimaryContainer: const Color(0xFF2B2785),
        secondaryContainer: const Color(0xFFEDEDF3),
        onSecondaryContainer: const Color(0xFF26262E),
        surface: const Color(0xFFFAFAFB),
        onSurface: const Color(0xFF17171C),
        onSurfaceVariant: const Color(0xFF5F5F6B),
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: const Color(0xFFF6F6F8),
        surfaceContainer: const Color(0xFFF1F1F4),
        surfaceContainerHigh: const Color(0xFFEDEDF1),
        surfaceContainerHighest: const Color(0xFFE6E6EB),
        outline: const Color(0xFFC6C6CF),
        outlineVariant: const Color(0xFFE4E4EA),
      );
    }
    return base.copyWith(
      primary: const Color(0xFF9D97FF),
      onPrimary: const Color(0xFF1B1663),
      primaryContainer: const Color(0xFF302B7A),
      onPrimaryContainer: const Color(0xFFE3E1FF),
      secondaryContainer: const Color(0xFF2A2A33),
      onSecondaryContainer: const Color(0xFFE6E6EE),
      surface: const Color(0xFF111114),
      onSurface: const Color(0xFFEDEDF2),
      onSurfaceVariant: const Color(0xFFA2A2AE),
      surfaceContainerLowest: const Color(0xFF0C0C0F),
      surfaceContainerLow: const Color(0xFF17171B),
      surfaceContainer: const Color(0xFF1C1C21),
      surfaceContainerHigh: const Color(0xFF222228),
      surfaceContainerHighest: const Color(0xFF2A2A31),
      outline: const Color(0xFF4A4A55),
      outlineVariant: const Color(0xFF2E2E36),
    );
  }

  static ThemeData _build(Brightness brightness) {
    final scheme = _scheme(brightness);
    final light = brightness == Brightness.light;
    final raised = light ? scheme.surfaceContainerLowest : scheme.surfaceContainer; // 카드·메뉴·대화상자 바탕
    RoundedRectangleBorder rounded(double r, {BorderSide side = BorderSide.none}) => RoundedRectangleBorder(borderRadius: BorderRadius.circular(r), side: side);
    final hairline = BorderSide(color: scheme.outlineVariant);
    final shadow = Colors.black.withValues(alpha: light ? 0.08 : 0.4);

    OutlineInputBorder field([BorderSide side = BorderSide.none]) => OutlineInputBorder(borderRadius: BorderRadius.circular(radiusMd), borderSide: side);
    final inputs = InputDecorationTheme(
      filled: true,
      fillColor: light ? scheme.surfaceContainer : scheme.surfaceContainerHigh,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: field(),
      enabledBorder: field(),
      disabledBorder: field(),
      focusedBorder: field(BorderSide(color: scheme.primary, width: 1.5)),
      errorBorder: field(BorderSide(color: scheme.error)),
      focusedErrorBorder: field(BorderSide(color: scheme.error, width: 1.5)),
      hintStyle: TextStyle(color: scheme.onSurfaceVariant.withValues(alpha: 0.8)),
      prefixIconColor: scheme.onSurfaceVariant,
      suffixIconColor: scheme.onSurfaceVariant,
    );
    final menuStyle = MenuStyle(
      backgroundColor: WidgetStatePropertyAll(raised),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(6),
      shadowColor: WidgetStatePropertyAll(shadow),
      shape: WidgetStatePropertyAll(rounded(radiusLg - 2, side: hairline)),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 6)),
    );
    final buttonShape = WidgetStatePropertyAll<OutlinedBorder>(rounded(radiusMd));
    const buttonSize = WidgetStatePropertyAll(Size(0, 40));
    const buttonPadding = WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16));
    const buttonText = WidgetStatePropertyAll(TextStyle(fontWeight: FontWeight.w600, fontSize: 14));

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      visualDensity: VisualDensity.standard,
      splashFactory: InkSparkle.splashFactory,
      extensions: [light ? StatusColors.light : StatusColors.dark],
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        titleTextStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: scheme.onSurface, letterSpacing: -0.2),
        shape: Border(bottom: hairline),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: raised,
        surfaceTintColor: Colors.transparent,
        shape: rounded(radiusLg, side: hairline),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1, space: 1),
      inputDecorationTheme: inputs,
      dropdownMenuTheme: DropdownMenuThemeData(inputDecorationTheme: inputs, menuStyle: menuStyle),
      menuTheme: MenuThemeData(style: menuStyle),
      menuButtonTheme: MenuButtonThemeData(
        style: ButtonStyle(
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 14)),
          minimumSize: const WidgetStatePropertyAll(Size(160, 40)),
          shape: WidgetStatePropertyAll(rounded(radiusSm)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: raised,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shadowColor: shadow,
        shape: rounded(radiusLg - 2, side: hairline),
        menuPadding: const EdgeInsets.symmetric(vertical: 6),
      ),
      dialogTheme: DialogThemeData(backgroundColor: raised, surfaceTintColor: Colors.transparent, shape: rounded(radiusXl)),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: raised,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(radiusXl))),
        showDragHandle: true,
      ),
      chipTheme: ChipThemeData(
        shape: rounded(radiusSm),
        side: BorderSide.none,
        backgroundColor: light ? scheme.surfaceContainer : scheme.surfaceContainerHigh,
        selectedColor: scheme.primaryContainer,
        secondarySelectedColor: scheme.primaryContainer,
        disabledColor: scheme.surfaceContainerLow,
        labelStyle: TextStyle(color: scheme.onSurface, fontSize: 13, fontWeight: FontWeight.w500),
        secondaryLabelStyle: TextStyle(color: scheme.onPrimaryContainer, fontSize: 13, fontWeight: FontWeight.w600),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        showCheckmark: false,
        iconTheme: IconThemeData(size: 16, color: scheme.onSurfaceVariant),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          shape: buttonShape,
          minimumSize: buttonSize,
          padding: buttonPadding,
          textStyle: buttonText,
          elevation: const WidgetStatePropertyAll(0),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          shape: buttonShape,
          minimumSize: buttonSize,
          padding: buttonPadding,
          textStyle: buttonText,
          elevation: const WidgetStatePropertyAll(0),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          shape: buttonShape,
          minimumSize: buttonSize,
          padding: buttonPadding,
          textStyle: buttonText,
          side: WidgetStateProperty.resolveWith(
            (s) => BorderSide(color: s.contains(WidgetState.disabled) ? scheme.outlineVariant : scheme.outline.withValues(alpha: 0.7)),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          shape: buttonShape,
          minimumSize: buttonSize,
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
          textStyle: buttonText,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(style: ButtonStyle(shape: WidgetStatePropertyAll(rounded(radiusMd)))),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: buttonShape,
          side: WidgetStatePropertyAll(hairline),
          textStyle: const WidgetStatePropertyAll(TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
          backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? scheme.primaryContainer : Colors.transparent),
          foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? scheme.onPrimaryContainer : scheme.onSurface),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 2,
        highlightElevation: 3,
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: rounded(radiusLg),
        extendedTextStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
      listTileTheme: ListTileThemeData(shape: rounded(radiusMd), iconColor: scheme.onSurfaceVariant),
      checkboxTheme: CheckboxThemeData(
        shape: rounded(4),
        side: BorderSide(color: scheme.outline, width: 1.5),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.transparent : scheme.outline),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        linearTrackColor: light ? scheme.surfaceContainerHighest : scheme.surfaceContainerHigh,
        linearMinHeight: 6,
        borderRadius: BorderRadius.circular(3),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: light ? const Color(0xFF26262E) : const Color(0xFFE6E6EE), borderRadius: BorderRadius.circular(6)),
        textStyle: TextStyle(color: light ? Colors.white : const Color(0xFF17171C), fontSize: 12),
        waitDuration: const Duration(milliseconds: 400),
      ),
      snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: rounded(radiusMd)),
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
