// lib/src/features/autolabel/application/local_models_provider.dart
//
// 오픈 모델 받기·지우기 상태와, 자동 라벨링 실행기(AutoLabelRunner)에 넘길 "묻기" 함수.
// 받은 모델은 브라우저 저장소에 있고, 여기서는 받았다는 표시와 크기만 이 기기 설정에 남깁니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/project/project_model.dart';
import '../data/local_model_engine.dart';
import '../domain/open_models.dart';
import 'auto_label_runner.dart';

enum LocalModelStatus { none, downloading, ready, error }

class LocalModelState {
  final LocalModelStatus status;
  final int loaded;
  final int total;
  final String? error;
  const LocalModelState(this.status, {this.loaded = 0, this.total = 0, this.error});

  /// 받는 중 진행률(0~1). 전체 크기를 아직 모르면 null.
  double? get progress => total > 0 ? (loaded / total).clamp(0.0, 1.0) : null;
}

final localModelEngineProvider = Provider<LocalModelEngine>((ref) => createLocalModelEngine());

class LocalModelsNotifier extends Notifier<Map<String, LocalModelState>> {
  static String prefKey(String id) => 'localmodel_ready_$id';

  @override
  Map<String, LocalModelState> build() {
    final prefs = ref.read(sharedPreferencesProvider);
    return {
      for (final m in openModels)
        m.id: switch (prefs.getInt(prefKey(m.id))) {
          final size? => LocalModelState(LocalModelStatus.ready, loaded: size, total: size),
          null => const LocalModelState(LocalModelStatus.none),
        },
    };
  }

  void _set(String id, LocalModelState s) => state = {...state, id: s};

  /// 받아서 불러옵니다. 이미 받았으면 보관본으로 바로 불러옵니다.
  Future<bool> download(OpenModel m) async {
    final engine = ref.read(localModelEngineProvider);
    final before = state[m.id];
    if (before?.status == LocalModelStatus.downloading) return false;
    _set(m.id, LocalModelState(LocalModelStatus.downloading, loaded: before?.loaded ?? 0, total: before?.total ?? 0));
    var lastPct = -1;
    try {
      await engine.load(
        m,
        onProgress: (loaded, total) {
          final pct = total > 0 ? loaded * 100 ~/ total : 0;
          if (pct == lastPct) return;
          lastPct = pct;
          _set(m.id, LocalModelState(LocalModelStatus.downloading, loaded: loaded, total: total));
        },
      );
      final size = state[m.id]?.total ?? 0;
      final keep = size > 0 ? size : (before?.total ?? 0);
      await ref.read(sharedPreferencesProvider).setInt(prefKey(m.id), keep);
      _set(m.id, LocalModelState(LocalModelStatus.ready, loaded: keep, total: keep));
      return true;
    } catch (e) {
      _set(m.id, LocalModelState(LocalModelStatus.error, error: '$e'));
      return false;
    }
  }

  Future<void> remove(OpenModel m) async {
    try {
      await ref.read(localModelEngineProvider).remove(m);
    } finally {
      await ref.read(sharedPreferencesProvider).remove(prefKey(m.id));
      _set(m.id, const LocalModelState(LocalModelStatus.none));
    }
  }
}

final localModelsProvider = NotifierProvider<LocalModelsNotifier, Map<String, LocalModelState>>(LocalModelsNotifier.new);

/// 오픈 모델로 항목 하나를 라벨링하는 함수(결과는 label_codec 형식).
AskLabel localModelAsk(LocalModelEngine engine, OpenModel model, Project project) => (files) async {
  final img = files.where((f) => f.isImage).firstOrNull ?? (throw const LocalModelNoResult('Not an image.'));
  if (model.task == OpenModelTask.zeroShotClassify) {
    return classificationToLabel(project, await engine.classify(model, img.bytes!, project.classes));
  }
  final boxes = await engine.detect(model, img.bytes!, labels: model.task == OpenModelTask.zeroShotDetect ? project.classes : null);
  return boxesToLabel(project, boxes);
};
