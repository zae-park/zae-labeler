import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

/// 웹에서 지원 언어 글자(한글·일본어·중국어·데바나가리)용 대체 글꼴을 미리 받아 둡니다.
///
/// 웹 엔진은 화면에 처음 나온 글자를 보고서야 그 글꼴을 내려받는데, 그 사이에 이미 자리 잡은 칩 등은
/// 글꼴이 도착한 뒤에도 크기가 다시 계산되지 않아 글자가 잘려 보일 수 있습니다(예: 힌디어 화면의 한국어 클래스 이름).
/// 앱이 뜰 때 보이지 않는 글 한 줄을 배치해 두면 시작 화면이 떠 있는 동안 글꼴이 준비됩니다.
class FontWarmup extends StatelessWidget {
  final Widget child;
  final bool enabled;
  const FontWarmup({super.key, required this.child, this.enabled = kIsWeb});

  /// 각 문자 체계에서 자주 쓰는 글자 몇 개(굵은 글씨도 함께).
  static const sample = '가한글 あア日本語 简体中文 हिन्दी';

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        // Offstage는 배치는 하되 그리지 않으므로 글꼴 요청만 일어납니다.
        const Offstage(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(sample, textDirection: TextDirection.ltr),
              Text(
                sample,
                textDirection: TextDirection.ltr,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        child,
      ],
    );
  }
}
