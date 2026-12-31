// main.dart
//
// 엔트리 포인트.
// - Flutter 엔진 초기화
// - Firebase 초기화
// - 시스템 로케일을 읽어 App 루트(ZaeLabeler)에 전달
// 나머지(Provider, 라우팅, 로컬라이제이션 등)는 app.dart가 담당합니다.
import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'src/app/app.dart';
import 'src/features/locale/locale.dart' show startLocale;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 번들한 ZaeSans(Pretendard 수정본) 글꼴의 라이선스(SIL OFL 1.1)를 앱 정보의 라이선스 목록에 넣습니다.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const ['ZaeSans (Pretendard)'], await rootBundle.loadString('assets/fonts/ZaeSans-OFL.txt'));
    yield LicenseEntryWithLineBreaks(const ['Lucide icons'], await rootBundle.loadString('assets/fonts/Lucide-LICENSE.txt'));
  });

  // 1) Firebase 초기화 (플랫폼별 옵션)
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // 2) 시스템 로케일(없으면 en) 전달. 소개 페이지에서 `?lang=`로 들어오면 그 언어.
  final systemLocale = startLocale(Uri.base, WidgetsBinding.instance.platformDispatcher.locales);

  // 3) 앱 실행
  runApp(ZaeLabeler(systemLocale: systemLocale));
}
