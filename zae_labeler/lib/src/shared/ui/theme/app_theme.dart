// lib/src/shared/ui/theme/app_theme.dart
//
// 앱 전체 테마. 색은 여기서만 정하고, 화면에서는 Theme.of(context)로 읽습니다.
// - Material 3, 시드 색 하나로 라이트/다크 ColorScheme 생성
// - 라벨링 상태(완료·경고·미완료)는 [StatusColors] 확장으로 제공
// - 뜻이 있는 색(성공·주의·AI·모름)은 [AppTones] 확장으로 제공: 화면에서 Colors.green 등을 직접 쓰지 않습니다
// - 모서리 반경은 radiusXs~radiusPill 토큰만 씁니다
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

class AppTheme {
  AppTheme._();

  /// 브랜드 시드 색(로고 보라)
  static const seed = Color(0xFF6D5DF6);

  /// 모서리 반경
  static const radiusXs = 8.0;
  static const radiusSm = 10.0;
  static const radiusMd = 12.0;
  static const radiusLg = 16.0;
  static const radiusXl = 26.0;

  /// 알약(끝이 완전히 둥근) 모양
  static const radiusPill = 999.0;

  /// 앱 글꼴(Pretendard 수정본). 묶음에 없는 글자는 기본 대체 글꼴로 그립니다.
  static const fontFamily = 'ZaeSans';

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  /// 시드 색에서 만든 색에, 표면은 살짝 따뜻한 회색 단계(종이 느낌)로 바꿔 차분하게 합니다.
  static ColorScheme _scheme(Brightness b) {
    final base = ColorScheme.fromSeed(seedColor: seed, brightness: b);
    if (b == Brightness.light) {
      return base.copyWith(
        primary: const Color(0xFF6D5DF6),
        onPrimary: Colors.white,
        primaryContainer: const Color(0xFFEEECFE),
        onPrimaryContainer: const Color(0xFF2E2483),
        secondaryContainer: const Color(0xFFECEBE6),
        onSecondaryContainer: const Color(0xFF24232A),
        error: const Color(0xFFD92D20),
        errorContainer: const Color(0xFFFEE4E2),
        onErrorContainer: const Color(0xFF7A271A),
        surface: const Color(0xFFF4F4F1),
        onSurface: const Color(0xFF1C1B22),
        onSurfaceVariant: const Color(0xFF6B6A73),
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: const Color(0xFFF0F0EC),
        surfaceContainer: const Color(0xFFEBEBE6),
        surfaceContainerHigh: const Color(0xFFE6E5E0),
        surfaceContainerHighest: const Color(0xFFDFDED8),
        outline: const Color(0xFFC8C7C0),
        outlineVariant: const Color(0xFFE6E5E0),
      );
    }
    return base.copyWith(
      primary: const Color(0xFFA99FFF),
      onPrimary: const Color(0xFF1E1666),
      primaryContainer: const Color(0xFF3A3190),
      onPrimaryContainer: const Color(0xFFE7E3FF),
      secondaryContainer: const Color(0xFF2B2A30),
      onSecondaryContainer: const Color(0xFFE8E7EC),
      error: const Color(0xFFF97066),
      errorContainer: const Color(0xFF55160C),
      onErrorContainer: const Color(0xFFFEE4E2),
      surface: const Color(0xFF131316),
      onSurface: const Color(0xFFEDECEF),
      onSurfaceVariant: const Color(0xFFA6A5AE),
      surfaceContainerLowest: const Color(0xFF0D0D10),
      surfaceContainerLow: const Color(0xFF19191D),
      surfaceContainer: const Color(0xFF1E1E22),
      surfaceContainerHigh: const Color(0xFF242428),
      surfaceContainerHighest: const Color(0xFF2C2C31),
      outline: const Color(0xFF4C4B54),
      outlineVariant: const Color(0xFF2E2E36),
    );
  }

  static ThemeData _build(Brightness brightness) {
    final scheme = _scheme(brightness);
    final light = brightness == Brightness.light;
    final raised = light ? scheme.surfaceContainerLowest : scheme.surfaceContainer; // 카드·메뉴·대화상자 바탕
    RoundedRectangleBorder rounded(double r, {BorderSide side = BorderSide.none}) => RoundedRectangleBorder(borderRadius: BorderRadius.circular(r), side: side);
    final hairline = BorderSide(color: scheme.outlineVariant);
    // 머리말·하단 막대처럼 화면 틀을 나누는 선: 카드 테두리보다 한 단계 진하게
    final chromeEdge = BorderSide(color: light ? const Color(0xFFDDDDE7) : const Color(0xFF33333C));
    final shadow = (light ? const Color(0xFF1C1B22) : Colors.black).withValues(alpha: light ? 0.10 : 0.4);
    // 카드 테두리는 아주 옅게, 그림자로 띄웁니다.
    final cardEdge = BorderSide(color: scheme.outlineVariant.withValues(alpha: light ? 0.7 : 1));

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
    final buttonShape = WidgetStatePropertyAll<OutlinedBorder>(rounded(radiusSm));
    const buttonSize = WidgetStatePropertyAll(Size(0, 42));
    const buttonPadding = WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 18));
    const buttonText = WidgetStatePropertyAll(TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600, fontSize: 14, letterSpacing: -0.1));

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      textTheme: _text(scheme),
      scaffoldBackgroundColor: scheme.surface,
      // Lucide 선 아이콘은 Material 아이콘보다 꽉 차 보여 한 단계 작게
      iconTheme: IconThemeData(size: 22, color: scheme.onSurface),
      visualDensity: VisualDensity.standard,
      // 안드로이드식 반짝이는 물결 대신 옅고 짧은 물결
      splashFactory: InkRipple.splashFactory,
      hoverColor: scheme.onSurface.withValues(alpha: 0.04),
      // 기본 뒤로 가기·닫기 아이콘도 둥근 모양으로
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const Icon(LucideIcons.arrowLeft),
        closeButtonIconBuilder: (_) => const Icon(LucideIcons.x),
        drawerButtonIconBuilder: (_) => const Icon(LucideIcons.menu),
      ),
      highlightColor: Colors.transparent,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _FadeSlidePageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: _FadeSlidePageTransitionsBuilder(),
          TargetPlatform.windows: _FadeSlidePageTransitionsBuilder(),
          TargetPlatform.linux: _FadeSlidePageTransitionsBuilder(),
          TargetPlatform.fuchsia: _FadeSlidePageTransitionsBuilder(),
        },
      ),
      extensions: [light ? StatusColors.light : StatusColors.dark, light ? AppTones.light : AppTones.dark],
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        // 딱딱한 밑줄 대신, 내용이 밑으로 지나갈 때만 옅은 그림자
        scrolledUnderElevation: 3,
        shadowColor: shadow,
        // 본문(옅은 회색)과 구분되게 머리말은 한 단계 밝은 바탕 + 아래 선
        backgroundColor: raised,
        shape: Border(bottom: chromeEdge),
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        titleTextStyle: TextStyle(fontFamily: fontFamily, fontSize: 18, fontWeight: FontWeight.w700, color: scheme.onSurface, letterSpacing: -0.3),
      ),
      cardTheme: CardThemeData(
        // 바탕(따뜻한 회색) 위에 흰 카드를 옅은 그림자로 띄워 층을 줍니다.
        elevation: light ? 2 : 0,
        shadowColor: shadow,
        margin: EdgeInsets.zero,
        color: raised,
        surfaceTintColor: Colors.transparent,
        shape: rounded(radiusLg, side: cardEdge),
      ),
      dividerTheme: DividerThemeData(color: chromeEdge.color, thickness: 1, space: 1),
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
        dragHandleColor: scheme.outline,
        // 시트 뒤 화면을 확실히 어둡게 해 시트가 떠 보이게
        modalBarrierColor: Colors.black.withValues(alpha: light ? 0.32 : 0.55),
        modalElevation: 8,
        shadowColor: shadow,
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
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
      snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: rounded(radiusLg)),
    );
  }
}

/// 글자 크기·굵기·자간. 한글은 기본 자간이 넓어 보여 살짝 좁히고, 줄 간격은 넉넉히 둡니다.
TextTheme _text(ColorScheme scheme) {
  TextStyle t(double size, FontWeight weight, {double tracking = -0.2, double height = 1.4}) =>
      TextStyle(fontFamily: AppTheme.fontFamily, fontSize: size, fontWeight: weight, letterSpacing: tracking, height: height, color: scheme.onSurface);
  return TextTheme(
    displayLarge: t(48, FontWeight.w700, tracking: -1.2, height: 1.15),
    displayMedium: t(40, FontWeight.w700, tracking: -1.0, height: 1.15),
    displaySmall: t(32, FontWeight.w700, tracking: -0.8, height: 1.2),
    headlineLarge: t(28, FontWeight.w700, tracking: -0.6, height: 1.25),
    headlineMedium: t(24, FontWeight.w700, tracking: -0.5, height: 1.3),
    headlineSmall: t(20, FontWeight.w700, tracking: -0.4, height: 1.3),
    titleLarge: t(18, FontWeight.w600, tracking: -0.3, height: 1.35),
    titleMedium: t(16, FontWeight.w600, tracking: -0.2),
    titleSmall: t(14, FontWeight.w600, tracking: -0.1),
    bodyLarge: t(16, FontWeight.w400, tracking: -0.2, height: 1.5),
    bodyMedium: t(14, FontWeight.w400, tracking: -0.1, height: 1.5),
    bodySmall: t(12.5, FontWeight.w400, tracking: 0, height: 1.45),
    labelLarge: t(14, FontWeight.w600, tracking: -0.1),
    labelMedium: t(12.5, FontWeight.w500, tracking: 0),
    labelSmall: t(11.5, FontWeight.w500, tracking: 0),
  );
}

/// 화면 전환: 새 화면이 살짝 아래에서 올라오며 나타납니다(안드로이드식 확대 전환 대신).
class _FadeSlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const _FadeSlidePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.025), end: Offset.zero).animate(curved),
        child: child,
      ),
    );
  }
}

/// 라벨링 진행 상태 색상. complete는 "라벨 있음"(검수 전)이라 승인(초록, AppTones.success)과 다른 색을 씁니다.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  final Color complete;
  final Color warning;
  final Color incomplete;

  const StatusColors({required this.complete, required this.warning, required this.incomplete});

  static const light = StatusColors(complete: Color(0xFF475569), warning: Color(0xFFD97706), incomplete: Color(0xFFDFDED8));
  static const dark = StatusColors(complete: Color(0xFF94A3B8), warning: Color(0xFFFBBF24), incomplete: Color(0xFF3A3940));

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

/// 뜻이 있는 색. 성공(확인됨·연결됨)·주의(바뀜·다시 제출)·AI 제안·모르는 클래스.
/// 위험·오류는 [ColorScheme.error]를 씁니다.
@immutable
class AppTones extends ThemeExtension<AppTones> {
  final Color success;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color caution;
  final Color cautionContainer;
  final Color onCautionContainer;
  final Color ai;
  final Color unknown;

  const AppTones({
    required this.success,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.caution,
    required this.cautionContainer,
    required this.onCautionContainer,
    required this.ai,
    required this.unknown,
  });

  static const light = AppTones(
    success: Color(0xFF16A34A),
    successContainer: Color(0xFFDCFCE7),
    onSuccessContainer: Color(0xFF14532D),
    caution: Color(0xFFD97706),
    cautionContainer: Color(0xFFFEF3C7),
    onCautionContainer: Color(0xFF78350F),
    ai: Color(0xFF9333EA),
    unknown: Color(0xFF9CA3AF),
  );
  static const dark = AppTones(
    success: Color(0xFF4ADE80),
    successContainer: Color(0xFF14361F),
    onSuccessContainer: Color(0xFFBBF7D0),
    caution: Color(0xFFFBBF24),
    cautionContainer: Color(0xFF3B2A0A),
    onCautionContainer: Color(0xFFFDE68A),
    ai: Color(0xFFC084FC),
    unknown: Color(0xFF6B7280),
  );

  static AppTones of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppTones>() ?? (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  AppTones copyWith({Color? success, Color? caution, Color? ai, Color? unknown}) => AppTones(
    success: success ?? this.success,
    successContainer: successContainer,
    onSuccessContainer: onSuccessContainer,
    caution: caution ?? this.caution,
    cautionContainer: cautionContainer,
    onCautionContainer: onCautionContainer,
    ai: ai ?? this.ai,
    unknown: unknown ?? this.unknown,
  );

  @override
  AppTones lerp(ThemeExtension<AppTones>? other, double t) {
    if (other is! AppTones) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppTones(
      success: l(success, other.success),
      successContainer: l(successContainer, other.successContainer),
      onSuccessContainer: l(onSuccessContainer, other.onSuccessContainer),
      caution: l(caution, other.caution),
      cautionContainer: l(cautionContainer, other.cautionContainer),
      onCautionContainer: l(onCautionContainer, other.onCautionContainer),
      ai: l(ai, other.ai),
      unknown: l(unknown, other.unknown),
    );
  }
}

extension AppTonesX on BuildContext {
  /// 뜻이 있는 색: context.tones.success 등
  AppTones get tones => AppTones.of(this);
}
