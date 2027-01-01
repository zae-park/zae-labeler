// lib/src/features/label/application/view_models/labeling_view_model.dart
import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:zae_labeler/src/core/logic/item_stage.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/unified_data.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';
import 'package:zae_labeler/src/infra/storage/interface_storage_helper.dart';

import '../../domain/label_input_mapper.dart';
import '../label_use_cases.dart';
import 'labeling_data_manager.dart';

/// 라벨 저장 상태(화면 상단 표시용).
enum SaveState { idle, saving, saved, failed }

/// 라벨링 화면 공통 ViewModel. 모드별 VM(분류/교차/세그멘테이션)이 상속합니다.
///
/// ### 단일 소스 원칙
/// - 데이터 목록·포커스·렌더 캐시: [dataManager]
/// - 라벨: [_labels] (dataId → LabelModel). 초기화 시 저장소에서 **한 번** 일괄 로드
/// - 상태: [_statuses] (dataId → LabelStatus). 라벨이 바뀐 항목만 **증분** 갱신
///
/// 라벨 변경은 [commitLabel] 한 곳을 거치며, 메모리 반영 → 알림 → 저장(1회) 순서로 처리합니다.
/// 생명주기(생성·초기화·dispose)는 Riverpod provider가 소유합니다(`labeling_providers.dart`).
/// 라벨 변경 한 건(작업 이력용).
typedef LabelChange = ({String itemId, String itemName, LabelStatus before, LabelStatus after});

/// 방금 고른 라벨(화면에 잠깐 보여 주는 확인 표시용). [seq]는 같은 라벨을 연달아 골라도 다시 보이게 합니다.
typedef LabelPick = ({int index, String text, int? classIndex, int seq});

abstract class LabelingViewModel extends ChangeNotifier {
  final Project project;
  final LabelUseCases labelUseCases;
  final LabelingDataManager dataManager;
  final LabelInputMapper inputMapper;

  final Map<String, LabelModel> _labels = {};
  final Map<String, LabelStatus> _statuses = {};

  /// 상태별 개수(항목이 많아도 화면을 그릴 때마다 전체를 세지 않도록 증분 관리)
  final Map<LabelStatus, int> _counts = {};
  bool _initialized = false;
  bool _disposed = false;
  int _renderRequest = 0;
  bool _renderPending = false;

  int _savesInFlight = 0;
  SaveState _saveState = SaveState.idle;
  Object? _saveError;
  ({String dataId, LabelModel model, String dataPath})? _failedSave;

  /// 라벨을 고르면 다음 항목으로 넘어갈지. 모드별 VM이 [advanceIfEnabled]로 사용합니다.
  bool autoAdvance = false;

  /// 자동으로 넘기기 전에 고른 것을 보여 주는 시간(앱에서는 짧게 둡니다. 테스트·기본은 바로).
  Duration advanceDelay = Duration.zero;

  /// 방금 고른 라벨. 화면이 그림 위에 잠깐 "○○ ✓"를 띄웁니다.
  final ValueNotifier<LabelPick?> lastPick = ValueNotifier(null);
  int _pickSeq = 0;
  Timer? _advanceTimer;
  Completer<void>? _advanceWait;

  LabelingViewModel({
    required this.project,
    required StorageHelperInterface storageHelper,
    required this.labelUseCases,
    LabelingDataManager? dataManager,
    LabelInputMapper? inputMapper,
    LocalFileStore? files,
  }) : dataManager = dataManager ?? LabelingDataManager(project: project, storageHelper: storageHelper, files: files),
       inputMapper = inputMapper ?? LabelInputMapper.forMode(project.mode);

  /// 라벨이 바뀔 때마다 불립니다(작업 이력용). 상태가 그대로 미완료면 부르지 않습니다.
  void Function(LabelChange change)? onLabelChanged;

  /// 진행 상황이 바뀌거나 화면을 열 때 불립니다(진행 추이 기록용).
  void Function(int complete, int warning, int total)? onProgress;

  LabelingMode get mode => project.mode;
  bool get isInitialized => _initialized;
  bool get isDisposed => _disposed;

  // ──────────────────────────────────────────────────────────────────────────
  // Lifecycle
  // ──────────────────────────────────────────────────────────────────────────

  /// 데이터 로드 → 라벨 일괄 로드 → 상태 계산 → 첫 항목 렌더 준비.
  Future<void> initialize() async {
    await dataManager.load();

    _labels
      ..clear()
      ..addAll(await labelUseCases.loadMap(project.id));
    _statuses.clear();
    _counts.clear();
    for (final info in dataManager.dataInfos) {
      final st = labelUseCases.statusOf(project, _labels[info.id]);
      _statuses[info.id] = st;
      _counts[st] = (_counts[st] ?? 0) + 1;
    }

    await postInitialize();
    await _prepareCurrentRender();
    _initialized = true;
    onProgress?.call(completeCount, warningCount, totalCount);
    notify();
  }

  /// 밖에서(AI 초벌 등) 저장된 라벨이 바뀐 뒤: 라벨과 상태를 다시 읽고 현재 항목을 다시 그립니다.
  Future<void> reloadLabels() async {
    _labels
      ..clear()
      ..addAll(await labelUseCases.loadMap(project.id));
    _statuses.clear();
    _counts.clear();
    for (final info in dataManager.dataInfos) {
      final st = labelUseCases.statusOf(project, _labels[info.id]);
      _statuses[info.id] = st;
      _counts[st] = (_counts[st] ?? 0) + 1;
    }
    onProgress?.call(completeCount, warningCount, totalCount);
    await refreshCurrentItem();
  }

  /// 초기화 직후 모드별 추가 작업(예: 교차 쌍 생성).
  @protected
  Future<void> postInitialize() async {}

  /// 포커스 이동 직후 모드별 추가 작업.
  @protected
  Future<void> postMove() async {}

  @override
  void dispose() {
    _disposed = true;
    _cancelAdvanceWait();
    lastPick.dispose();
    dataManager.dispose();
    super.dispose();
  }

  /// dispose 이후 늦게 끝난 비동기 작업이 알림을 보내지 않도록 보호합니다.
  @protected
  void notify() {
    if (!_disposed) notifyListeners();
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Navigation
  // ──────────────────────────────────────────────────────────────────────────

  bool get hasNext => dataManager.hasNext;
  bool get hasPrevious => dataManager.hasPrevious;

  Future<void> moveNext() => _moveTo(dataManager.moveNext, canMove: hasNext);
  Future<void> movePrevious() => _moveTo(dataManager.movePrevious, canMove: hasPrevious);
  Future<void> jumpTo(int index) => _moveTo(() => dataManager.jumpTo(index), canMove: index != dataManager.currentIndex);

  Future<void> _moveTo(void Function() move, {required bool canMove}) async {
    if (!canMove) return;
    move();
    await refreshCurrentItem();
  }

  /// 이 기기에 파일을 새로 받은 뒤: 읽어 둔 내용을 버리고 현재 항목을 다시 그립니다.
  Future<void> reloadFiles() async {
    dataManager.forgetLoaded();
    await refreshCurrentItem();
  }

  /// 포커스가 바뀐 뒤 호출합니다: 즉시 알림(뷰어는 로딩 표시) → 현재 항목 준비 → [postMove] → 알림.
  @protected
  Future<void> refreshCurrentItem() async {
    _renderPending = true;
    notify();
    await _prepareCurrentRender();
    await postMove();
    notify();
  }

  /// 현재 항목의 내용을 읽고 렌더 소스를 준비한 뒤, 주변을 백그라운드로 프리로드합니다.
  /// 여러 항목을 함께 보여주는 모드(교차 분류)는 override합니다.
  @protected
  Future<void> prepareCurrentItem() async {
    await dataManager.ensureRenderableReadyForCurrent();
    unawaited(dataManager.preloadAround());
  }

  /// 빠르게 연속 이동한 경우 마지막 요청만 pending 플래그를 해제합니다.
  Future<void> _prepareCurrentRender() async {
    final request = ++_renderRequest;
    _renderPending = true;
    try {
      await prepareCurrentItem();
    } catch (e) {
      debugPrint('[LabelingViewModel] render prepare failed: $e');
    } finally {
      if (request == _renderRequest) _renderPending = false;
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Labels
  // ──────────────────────────────────────────────────────────────────────────

  /// 저장된 라벨(없으면 null).
  LabelModel? savedLabelOf(String dataId) => _labels[dataId];

  /// 라벨(없으면 해당 모드의 빈 라벨).
  LabelModel labelOf(String dataId) => _labels[dataId] ?? LabelModelFactory.createNew(mode, dataId: dataId);

  /// 현재 포커스 데이터의 라벨. 데이터가 없으면 null.
  LabelModel? get currentLabel => dataManager.isEmpty ? null : labelOf(dataManager.currentInfo.id);

  /// 현재 포커스 데이터에 UI 입력을 반영합니다. (입력 → [inputMapper] → [commitLabel])
  Future<void> applyInput(dynamic input) async {
    if (dataManager.isEmpty) return;
    final info = dataManager.currentInfo;
    final dataPath = info.filePath ?? '';
    await commitLabel(
      info.id,
      inputMapper.map(input, dataId: info.id, dataPath: dataPath),
      dataPath: dataPath,
    );
  }

  /// 라벨 변경의 **유일한 진입점**: 메모리 반영 → 상태 증분 갱신 → 알림 → 저장 1회.
  ///
  /// 저장 실패는 예외로 던지지 않고 [saveState]에 남깁니다(화면에서 다시 시도).
  @protected
  Future<void> commitLabel(String dataId, LabelModel model, {String dataPath = ''}) async {
    final previous = labelUseCases.statusOf(project, _labels[dataId]);
    _labels[dataId] = model;
    final after = labelUseCases.statusOf(project, model);
    final before = _statuses[dataId];
    if (before != null) {
      _statuses[dataId] = after;
      if (after != before) {
        _counts[before] = (_counts[before] ?? 1) - 1;
        _counts[after] = (_counts[after] ?? 0) + 1;
      }
    }
    if (!(previous == LabelStatus.incomplete && after == LabelStatus.incomplete)) {
      onLabelChanged?.call((itemId: dataId, itemName: _nameFor(dataId), before: previous, after: after));
    }
    onProgress?.call(completeCount, warningCount, totalCount);
    await _save(dataId, model, dataPath);
  }

  String _nameFor(String dataId) {
    if (dataId == currentItemId) return currentItemName;
    try {
      return dataManager.infoFor(dataId).fileName;
    } catch (_) {
      return dataId;
    }
  }

  Future<void> _save(String dataId, LabelModel model, String dataPath) async {
    _savesInFlight++;
    _saveState = SaveState.saving;
    notify();
    try {
      await labelUseCases.save(projectId: project.id, dataId: dataId, dataPath: dataPath, model: model);
      if (_failedSave?.dataId == dataId) _failedSave = null;
    } catch (e) {
      debugPrint('[LabelingViewModel] save failed ($dataId): $e');
      _saveError = e;
      _failedSave = (dataId: dataId, model: model, dataPath: dataPath);
    } finally {
      _savesInFlight--;
      if (_savesInFlight == 0) _saveState = _failedSave == null ? SaveState.saved : SaveState.failed;
      notify();
    }
  }

  /// 라벨을 통째로 바꿉니다(공동 작업 충돌에서 한쪽을 고를 때). 저장하고, 현재 항목이면 다시 그립니다.
  Future<void> replaceLabel(String dataId, LabelModel model) async {
    await commitLabel(dataId, model, dataPath: model.dataPath ?? '');
    if (dataId == currentItemId) await refreshCurrentItem();
  }

  SaveState get saveState => _saveState;
  Object? get saveError => _saveError;

  /// 마지막으로 실패한 저장을 다시 시도합니다.
  Future<void> retrySave() async {
    final f = _failedSave;
    if (f == null) return;
    await _save(f.dataId, f.model, f.dataPath);
  }

  /// [autoAdvance]가 켜져 있으면 다음 항목으로 이동합니다.
  ///
  /// [picked]를 주면 고른 것을 [lastPick]으로 알리고, [advanceDelay]만큼 보여 준 뒤 넘어갑니다.
  /// 그 사이 사용자가 다른 항목으로 옮겼다면 넘기지 않습니다.
  @protected
  Future<void> advanceIfEnabled({String? picked, int? classIndex}) async {
    final from = currentIndex;
    if (picked != null && !_disposed) lastPick.value = (index: from, text: picked, classIndex: classIndex, seq: ++_pickSeq);
    if (!autoAdvance || !hasNext) return;
    if (advanceDelay > Duration.zero) {
      // 화면을 닫으면 취소되는 타이머로 기다립니다(연달아 고르면 앞의 대기는 끝냄)
      _cancelAdvanceWait();
      final wait = _advanceWait = Completer<void>();
      _advanceTimer = Timer(advanceDelay, () {
        if (!wait.isCompleted) wait.complete();
      });
      await wait.future;
      if (_disposed || currentIndex != from || !identical(_advanceWait, wait)) return;
      _advanceWait = null;
    }
    await moveNext();
  }

  void _cancelAdvanceWait() {
    _advanceTimer?.cancel();
    _advanceTimer = null;
    final w = _advanceWait;
    _advanceWait = null;
    if (w != null && !w.isCompleted) w.complete();
  }

  /// [index]번째 항목에 단 클래스의 순서(번호 줄 색칠용). 분류처럼 클래스 하나로 말할 수 있는 모드만 값이 있습니다.
  int? classIndexAt(int index) => null;

  // ──────────────────────────────────────────────────────────────────────────
  // Progress (데이터 단위 기본 구현. 교차 분류는 쌍 단위로 override)
  // ──────────────────────────────────────────────────────────────────────────

  LabelStatus statusOf(String dataId) => _statuses[dataId] ?? LabelStatus.incomplete;

  /// 탐색 단위(데이터, 교차 분류는 쌍) [index]번째 항목의 상태.
  LabelStatus statusAt(int index) => statusOf(dataManager.dataInfos[index].id);

  /// AI가 초벌했고 사람이 아직 확인하지 않은 항목인지(검수 표시 기준). 앱에서는 provider가 채웁니다.
  bool Function(String itemId) isAiDraft = _never;
  static bool _never(String _) => false;

  /// 지금 검수 기록(검수 표시, 승인 지문). 앱에서는 provider가 채웁니다.
  ProjectReview Function() reviewOf = _noReview;
  static ProjectReview _noReview() => ProjectReview.empty;

  /// [index]번째 항목의 단계와 "승인 뒤 바뀜" 여부(필름 띠, 항목 목록, 라벨링 화면 알림에 씀)
  ({ItemStage stage, bool changed}) stageAt(int index) {
    final id = itemIdAt(index);
    final review = reviewOf();
    final changed = review.isChangedSinceApproval(id, savedLabelOf(id));
    return (stage: itemStageOf(labeled: statusAt(index) != LabelStatus.incomplete, mark: review[id], changedSinceApproval: changed), changed: changed);
  }

  /// 라벨이 있고 AI 초벌 확인을 기다리는 항목
  bool isAiDraftAt(int index) => statusAt(index) != LabelStatus.incomplete && isAiDraft(itemIdAt(index));

  /// 완료 상태 중 AI 초벌 확인을 기다리는 항목 수
  int get aiDraftCount {
    var n = 0;
    for (var i = 0; i < totalCount; i++) {
      if (statusAt(i) == LabelStatus.complete && isAiDraft(itemIdAt(i))) n++;
    }
    return n;
  }

  /// 현재 다음부터 한 바퀴 돌며 손볼 첫 항목(완료되지 않았거나 AI 초벌 확인 대기)의 위치. 없으면 null.
  int? nextIncompleteIndex() {
    final n = totalCount;
    for (var step = 1; step <= n; step++) {
      final i = (currentIndex + step) % n;
      if (statusAt(i) != LabelStatus.complete || isAiDraft(itemIdAt(i))) return i;
    }
    return null;
  }

  /// 처음부터 보아 첫 AI 초벌(확인 대기) 위치. 없으면 null.
  int? firstAiDraftIndex() {
    for (var i = 0; i < totalCount; i++) {
      if (isAiDraftAt(i)) return i;
    }
    return null;
  }

  /// 다음 미완료 항목으로 이동합니다. 이동했으면 true.
  Future<bool> moveToNextIncomplete() async {
    final i = nextIncompleteIndex();
    if (i == null) return false;
    if (i != currentIndex) await jumpTo(i);
    return true;
  }

  Future<void> moveFirst() => jumpTo(0);
  Future<void> moveLast() => jumpTo(totalCount - 1);

  int get totalCount => dataManager.totalCount;
  int get currentIndex => dataManager.currentIndex;
  int get completeCount => _counts[LabelStatus.complete] ?? 0;
  int get warningCount => _counts[LabelStatus.warning] ?? 0;
  int get incompleteCount => totalCount - completeCount;
  double get progressRatio => totalCount == 0 ? 0.0 : completeCount / totalCount;

  /// 진행 표시줄에 보일 현재 항목 이름.
  String get currentItemName => dataManager.isEmpty ? '' : dataManager.currentInfo.fileName;

  /// 항목 목록에 보일 이름.
  String itemNameAt(int index) => dataManager.dataInfos[index].fileName;

  /// 항목 id(검수 표시 키). 교차 분류는 쌍 id.
  String itemIdAt(int index) => dataManager.dataInfos[index].id;

  /// 항목 목록 썸네일에 쓸 데이터(이미지가 아니면 null).
  DataInfo? thumbnailInfoAt(int index) {
    final info = dataManager.dataInfos[index];
    return LabelingDataManager.isImageInfo(info) ? info : null;
  }

  /// 현재 탐색 단위의 id(라벨·검수 표시의 키). 교차 분류는 pairId.
  String get currentItemId => dataManager.isEmpty ? '' : dataManager.currentInfo.id;

  // ──────────────────────────────────────────────────────────────────────────
  // Data / Render
  // ──────────────────────────────────────────────────────────────────────────

  /// 현재 항목의 내용(아직 읽는 중이면 내용 없는 항목).
  UnifiedData get currentData => dataManager.currentData;
  bool get isEmpty => dataManager.isEmpty;

  /// 현재 아이템의 렌더 소스(String URL | Uint8List | Map/List | null).
  Object? currentRenderable() => dataManager.currentRenderable();

  /// 앞뒤 항목 중 이미 읽어 둔 그림의 렌더 소스(미리 풀어 두기용).
  List<Object> neighborImageSources() => [
    for (final i in [currentIndex + 1, currentIndex - 1])
      if (dataManager.imageSourceAt(i) case final Object s) s,
  ];

  /// 현재 아이템의 렌더 소스를 준비 중인지. 준비가 끝났는데도 소스가 없으면 뷰어가 자체 fallback으로 그립니다.
  bool get isRenderPending => _renderPending;

  // ──────────────────────────────────────────────────────────────────────────
  // Export
  // ──────────────────────────────────────────────────────────────────────────

  Future<String> exportAllLabels() => labelUseCases.exportProjectLabels(project.id, withData: true);
}
