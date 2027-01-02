// tool/site_images/site_images_test.dart
//
// 소개 사이트와 README에 넣는 흐름 그림 PNG를 앱의 안내 그림 그대로 만듭니다.
//
//   flutter test tool/site_images/site_images_test.dart
//
// 결과: web/site-img/<그림>-<언어>.png. 안내 그림이나 문구를 바꾸면 다시 돌려 주세요.
//
// 테스트 환경에는 시스템 글꼴 대체가 없어서, 일본어, 중국어, 힌디어 글자는 글꼴을 따로 구해
// SITE_FONT_DIR에 두어야 합니다(저장소에는 넣지 않음). 없는 언어는 건너뜁니다.
//   jp.ttf   ← google/fonts ofl/notosansjp/NotoSansJP[wght].ttf
//   cjk.ttf  ← 중국어 간체 글꼴. 큰 글꼴은 테스트 엔진이 읽지 못하므로 zh arb 글자만 남겨 줄여 주세요
//             (예: WenQuanYi Zen Hei를 fontTools로 TTF 하나로 뽑고 subset).
//   deva.ttf ← google/fonts ofl/notosansdevanagari/NotoSansDevanagari[wdth,wght].ttf
//
// 테스트 엔진은 한 번 실행 안에서 대체 글꼴이 섞이면 글자를 빈칸으로 그리는 일이 있어, 언어마다 따로 돌립니다.
//   for l in en ko es ja zh hi; do SITE_LANGS=$l SITE_FONT_DIR=/path/to/fonts flutter test tool/site_images/site_images_test.dart; done
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/shared/ui/guide/guide_dialog.dart';
import 'package:zae_labeler/src/shared/ui/guide/overview_diagrams.dart';
import 'package:zae_labeler/src/shared/ui/guide/work_cycle_guide.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

/// 사이트에 쓰는 그림: 이름 → 안내 한 장
final Map<String, GuideStep Function(AppLocalizations)> siteImages = {
  'work-cycle': workCycleGuideStep,
  'ai-overview': aiOverviewStep,
  'collab-overview': collabOverviewStep,
  'project-overview': projectOverviewStep,
};

/// 언어 → 그 언어 글자에 필요한 대체 글꼴(SITE_FONT_DIR 안 파일 이름)
const imageLangs = {
  'en': <String>[],
  'ko': <String>[],
  'es': <String>[],
  'ja': ['jp.ttf'],
  'zh': ['cjk.ttf'],
  'hi': ['deva.ttf'],
};

String _family(String file) => 'Site-${file.split('.').first}';

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final bytes = File(f).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await load('ZaeSans', [
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) 'assets/fonts/ZaeSans-$w.otf',
  ]);
  await load('Lucide', ['assets/fonts/Lucide.ttf']);
  final dir = Platform.environment['SITE_FONT_DIR'];
  if (dir == null) return;
  for (final file in {for (final code in _langs) ...imageLangs[code]!}) {
    if (File('$dir/$file').existsSync()) await load(_family(file), ['$dir/$file']);
  }
}

/// SITE_LANGS(쉼표로 구분)가 있으면 그 언어만
Iterable<String> get _langs {
  final only = Platform.environment['SITE_LANGS']?.split(',');
  return only == null ? imageLangs.keys : imageLangs.keys.where(only.contains);
}

bool _hasFonts(List<String> files) {
  final dir = Platform.environment['SITE_FONT_DIR'];
  return files.every((f) => dir != null && File('$dir/$f').existsSync());
}

void main() {
  testWidgets('흐름 그림 PNG 만들기', (tester) async {
    await tester.runAsync(_loadFonts);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(960, 540);
    addTearDown(tester.view.reset);
    final out = Directory('web/site-img')..createSync(recursive: true);
    for (final code in _langs) {
      final fonts = imageLangs[code]!;
      if (!_hasFonts(fonts)) {
        debugPrint('$code: SITE_FONT_DIR에 ${fonts.join(', ')}이 없어 건너뜁니다');
        continue;
      }
      final base = AppTheme.light();
      final theme = fonts.isEmpty ? base : base.copyWith(textTheme: base.textTheme.apply(fontFamilyFallback: [for (final f in fonts) _family(f)]));
      for (final MapEntry(key: name, value: step) in siteImages.entries) {
        final key = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme,
            locale: Locale(code),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
            color: const Color(0x00000000),
            home: Builder(
              builder: (context) {
                final theme = Theme.of(context);
                final s = step(AppLocalizations.of(context)!);
                return RepaintBoundary(
                  key: key,
                  child: DecoratedBox(
                    // 무대(320×180)의 모서리를 3배 크기에 맞춰 둥글게, 바깥은 투명
                    decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(AppTheme.radiusMd * 3)),
                    child: SizedBox.expand(child: CustomPaint(painter: s.scene(0, false, theme))),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File('${out.path}/$name-$code.png').writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      }
    }
  });
}
