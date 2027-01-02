// lib/src/features/label/application/view_models/classification_labeling_view_model.dart
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/unified_data.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/logic/cross_pairing.dart';

import 'labeling_data_manager.dart';
import 'labeling_view_model.dart';

/// 단일/다중 분류 라벨링 VM.
class ClassificationLabelingViewModel extends LabelingViewModel {
  ClassificationLabelingViewModel({required super.project, required super.storageHelper, required super.labelUseCases, super.dataManager, super.files});

  bool get isMultiLabel => mode == LabelingMode.multiClassification;

  Set<String> get _currentSet {
    final v = currentLabel?.label;
    return v is Set<String> ? v : <String>{};
  }

  /// 현재 데이터에서 [labelItem]이 선택되어 있는지.
  bool isLabelSelected(String labelItem) {
    final v = currentLabel?.label;
    return isMultiLabel ? _currentSet.contains(labelItem) : v == labelItem;
  }

  /// 클릭 토글: 다중 분류는 집합에서 추가/제거, 단일 분류는 같은 항목을 다시 누르면 해제.
  Future<void> toggleLabel(String labelItem) {
    if (isMultiLabel) {
      final next = Set<String>.from(_currentSet);
      if (!next.remove(labelItem)) next.add(labelItem);
      return applyInput(next);
    }
    if (isLabelSelected(labelItem)) return applyInput(null);
    return _selectSingle(labelItem);
  }

  /// 숫자 단축키: 단일 분류는 선택(해제하지 않음), 다중 분류는 토글.
  Future<void> applyShortcut(String labelItem) => isMultiLabel ? toggleLabel(labelItem) : _selectSingle(labelItem);

  /// 단일 분류 선택 → (켜져 있으면) 다음 항목으로.
  Future<void> _selectSingle(String labelItem) async {
    await applyInput(labelItem);
    final i = project.classes.indexOf(labelItem);
    await advanceIfEnabled(picked: labelItem, classIndex: i < 0 ? null : i);
  }

  @override
  int? classIndexAt(int index) {
    final v = savedLabelOf(itemIdAt(index))?.label;
    final name = v is String ? v : (v is Set<String> && v.length == 1 ? v.first : null);
    if (name == null) return null;
    final i = project.classes.indexOf(name);
    return i < 0 ? null : i;
  }
}

/// 교차(쌍) 분류 라벨링 VM.
///
/// 데이터 n개로 만든 nC2 쌍을 순서대로 탐색하며, 각 쌍의 relation을 [CrossDataPair.pairId]로 저장합니다.
/// relation은 라벨 맵(단일 소스)에서 바로 읽으므로 별도 복제 상태를 두지 않습니다.
class CrossClassificationLabelingViewModel extends LabelingViewModel {
  CrossClassificationLabelingViewModel({required super.project, required super.storageHelper, required super.labelUseCases, super.dataManager, super.files});

  List<CrossDataPair> _pairs = const [];
  int _pairIndex = 0;

  @override
  Future<void> postInitialize() async {
    _pairs = generateCrossPairs([for (final info in dataManager.dataInfos) info.id]);
    _pairIndex = 0;
  }

  List<CrossDataPair> get pairs => _pairs;
  CrossDataPair? get currentPair => _pairs.isEmpty ? null : _pairs[_pairIndex];

  /// 저장된 relation(없으면 빈 문자열).
  String relationOf(CrossDataPair pair) {
    final saved = savedLabelOf(pair.pairId);
    final v = saved?.label;
    return v is CrossDataPair ? v.relation : '';
  }

  UnifiedData get currentSourceData => dataManager.dataFor(currentPair!.sourceId);
  UnifiedData get currentTargetData => dataManager.dataFor(currentPair!.targetId);

  /// 쌍의 두 데이터를 함께 읽습니다.
  @override
  Future<void> prepareCurrentItem() async {
    final p = currentPair;
    if (p == null) return;
    await Future.wait([dataManager.ensureLoaded(p.sourceId), dataManager.ensureLoaded(p.targetId)]);
  }

  bool isLabelSelected(String relation) {
    final p = currentPair;
    return p != null && relationOf(p) == relation;
  }

  /// 현재 쌍의 relation 설정.
  Future<void> setRelation(String relation) async {
    final p = currentPair;
    if (p == null) return;
    final id = p.pairId;
    final model = inputMapper.map(
      p.copyWith(relation: relation),
      dataId: id,
      dataPath: '',
    );
    await commitLabel(id, model);
    if (relation.isNotEmpty) {
      final i = project.classes.indexOf(relation);
      await advanceIfEnabled(picked: relation, classIndex: i < 0 ? null : i);
    }
  }

  /// 같은 relation을 다시 누르면 해제.
  Future<void> toggleLabel(String relation) => setRelation(isLabelSelected(relation) ? '' : relation);

  // ── 쌍 단위 탐색 ──
  @override
  bool get hasNext => _pairIndex < _pairs.length - 1;

  @override
  bool get hasPrevious => _pairIndex > 0;

  @override
  Future<void> moveNext() async {
    if (!hasNext) return;
    _pairIndex++;
    await refreshCurrentItem();
  }

  @override
  Future<void> movePrevious() async {
    if (!hasPrevious) return;
    _pairIndex--;
    await refreshCurrentItem();
  }

  @override
  Future<void> jumpTo(int index) async {
    if (index < 0 || index >= _pairs.length || index == _pairIndex) return;
    _pairIndex = index;
    await refreshCurrentItem();
  }

  // ── 쌍 단위 진행률 ──
  @override
  int get totalCount => _pairs.length;

  @override
  int get currentIndex => _pairIndex;

  @override
  String get currentItemId => currentPair?.pairId ?? '';

  /// 목록 화면 요약(`LabelUseCases.computeSummaryFor`)과 같은 규칙: 프로젝트 클래스에 있는 relation이면 완료,
  /// 클래스 목록에서 빠진 relation이면 경고.
  LabelStatus _pairStatus(CrossDataPair p) => labelUseCases.statusOf(project, savedLabelOf(p.pairId));

  @override
  LabelStatus statusAt(int index) => _pairStatus(_pairs[index]);

  @override
  int get completeCount => _pairs.where((p) => _pairStatus(p) == LabelStatus.complete).length;

  @override
  int get warningCount => _pairs.where((p) => _pairStatus(p) == LabelStatus.warning).length;

  @override
  String itemIdAt(int index) => _pairs[index].pairId;

  /// 쌍 번호와 데이터 번호가 달라 이웃 그림 미리 풀기는 하지 않습니다.
  @override
  List<Object> neighborImageSources() => const [];

  @override
  int? classIndexAt(int index) {
    final i = project.classes.indexOf(relationOf(_pairs[index]));
    return i < 0 ? null : i;
  }

  @override
  String itemNameAt(int index) {
    final p = _pairs[index];
    return '${dataManager.infoFor(p.sourceId).fileName} ↔ ${dataManager.infoFor(p.targetId).fileName}';
  }

  @override
  DataInfo? thumbnailInfoAt(int index) {
    final info = dataManager.infoFor(_pairs[index].sourceId);
    return LabelingDataManager.isImageInfo(info) ? info : null;
  }

  @override
  String get currentItemName {
    final p = currentPair;
    if (p == null) return '';
    return '${dataManager.infoFor(p.sourceId).fileName} ↔ ${dataManager.infoFor(p.targetId).fileName}';
  }
}
