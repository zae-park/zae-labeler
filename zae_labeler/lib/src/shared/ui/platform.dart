// lib/src/shared/ui/platform.dart
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

/// 휴대폰·태블릿처럼 손가락으로 쓰는 환경인지(안내 문구·손잡이 크기에 씁니다).
bool isTouchPlatform(BuildContext context) =>
    defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS || MediaQuery.sizeOf(context).width < 600;
