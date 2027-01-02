// lib/src/features/autolabel/application/ai_usage_provider.dart
//
// AI를 프로젝트에 마지막으로 적용한 기록(이 기기에만 보관). 모델 탭 카드에
// "최근 적용: 프로젝트 · 제안 n개 · 언제"를 보여 주는 데 씁니다.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';

/// 한 번의 적용 기록
class AiUsage {
  final String projectName;
  final int saved;
  final DateTime at;
  const AiUsage({required this.projectName, required this.saved, required this.at});

  Map<String, Object> toJson() => {'p': projectName, 's': saved, 't': at.millisecondsSinceEpoch};

  static AiUsage? fromJson(Object? j) {
    if (j is! Map) return null;
    final (p, s, t) = (j['p'], j['s'], j['t']);
    if (p is! String || s is! int || t is! int) return null;
    return AiUsage(projectName: p, saved: s, at: DateTime.fromMillisecondsSinceEpoch(t));
  }
}

/// 출처(Claude는 'claude', 오픈 모델은 모델 id)별 마지막 적용 기록.
class AiUsageNotifier extends Notifier<Map<String, AiUsage>> {
  static const prefKey = 'ai_last_use';

  /// Claude(내 API 키)의 기록 키
  static const claude = 'claude';

  @override
  Map<String, AiUsage> build() {
    final raw = ref.read(sharedPreferencesProvider).getString(prefKey);
    if (raw == null) return const {};
    try {
      final m = jsonDecode(raw);
      if (m is! Map) return const {};
      return {
        for (final e in m.entries)
          if (AiUsage.fromJson(e.value) case final u?) '${e.key}': u,
      };
    } on FormatException {
      return const {};
    }
  }

  Future<void> record(String source, {required String projectName, required int saved, DateTime? at}) async {
    state = {...state, source: AiUsage(projectName: projectName, saved: saved, at: at ?? DateTime.now())};
    await ref.read(sharedPreferencesProvider).setString(prefKey, jsonEncode({for (final e in state.entries) e.key: e.value.toJson()}));
  }
}

final aiUsageProvider = NotifierProvider<AiUsageNotifier, Map<String, AiUsage>>(AiUsageNotifier.new);
