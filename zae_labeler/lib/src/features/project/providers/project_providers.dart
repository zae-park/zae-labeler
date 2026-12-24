// lib/src/features/project/providers/project_providers.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/di/providers.dart';

import '../../../infra/infra_providers.dart';
import 'project_di.dart';
import '../../../infra/repositories/repository_providers.dart';

import '../../../infra/drop/file_drop.dart';
import '../../../infra/folder/folder_access.dart';
import '../../../core/models/data/file_type.dart';
import '../../../core/models/data/data_info.dart';
import '../../../core/models/label/data_compatibility.dart';
import '../../../core/models/label/label_model.dart' show LabelingMode;
import '../../../core/models/project/project_model.dart';
import '../../../core/models/project/project_review.dart';
import '../../activity/activity_event.dart';
import '../../data/services/unified_data_decoder.dart' show inlineBytesOf;
import '../../activity/activity_providers.dart';
import '../../../core/logic/labeling_summary.dart';
import '../logic/project_validator.dart';
import '../use_cases/edit_project_use_case.dart';

// ─────────────────────────────────────────────────────────────────────────────
// 프로젝트 목록
// ─────────────────────────────────────────────────────────────────────────────

/// 저장소의 프로젝트 목록. 스토리지가 바뀌면([storageRevisionProvider]) 자동으로 다시 읽습니다.
class ProjectListNotifier extends AsyncNotifier<List<Project>> {
  @override
  Future<List<Project>> build() {
    ref.watch(storageRevisionProvider);
    return ref.watch(projectUseCasesProvider).fetchAll();
  }

  List<Project> get _current => state.value ?? const [];

  /// 저장소에서 다시 읽습니다.
  Future<void> reload() async {
    ref.invalidateSelf();
    await future;
  }

  /// 메모리 목록만 갱신합니다(이미 저장된 프로젝트를 반영할 때).
  void syncLocal(Project project) {
    final list = [..._current];
    final i = list.indexWhere((p) => p.id == project.id);
    i < 0 ? list.add(project) : list[i] = project;
    state = AsyncData(List.unmodifiable(list));
  }

  /// 추가 또는 갱신 후 목록 전체를 저장합니다.
  Future<void> upsert(Project project) async {
    await _save(project);
    ref.invalidate(projectSummaryProvider(project.id));
  }

  /// 검수 표시만 바뀐 경우: 진행률(라벨만으로 계산)은 그대로라 라벨을 다시 읽지 않습니다.
  Future<void> _saveReview(Project project) => _save(project);

  Future<void> _save(Project project) async {
    syncLocal(project);
    await ref.read(projectUseCasesProvider).saveAll(_current);
  }

  /// 검수 표시를 바꿉니다([mark]가 null이면 지움). 프로젝트 정보로 저장·동기화됩니다.
  Future<void> setReviewMark(String projectId, String itemId, ReviewMark? mark) async {
    final p = _current.where((p) => p.id == projectId).firstOrNull;
    if (p == null || p.review[itemId] == mark) return;
    _recordReview(p, {itemId: mark});
    await _saveReview(p.copyWith(review: p.review.set(itemId, mark, by: _reviewer)));
  }

  /// 검수한 사람(로그인했으면 uid, 아니면 null)
  String? get _reviewer {
    final a = ref.read(activityActorProvider);
    return a == ActivityActor.local ? null : a.id;
  }

  /// 검수 표시 변경을 작업 이력에 남깁니다. 한 항목이면 항목 이름과 함께, 여러 항목이면 종류별로 묶어 한 건씩.
  void _recordReview(Project p, Map<String, ReviewMark?> marks) {
    ActivityType typeOf(ReviewMark? m) => switch (m?.status) {
      null => ActivityType.reviewCleared,
      ReviewStatus.approved => ActivityType.reviewApproved,
      ReviewStatus.needsFix => ActivityType.reviewNeedsFix,
      ReviewStatus.aiSuggested => ActivityType.reviewAiSuggested,
    };
    final changed = {
      for (final e in marks.entries)
        if (p.review[e.key] != e.value) e.key: e.value,
    };
    if (changed.isEmpty) return;
    if (changed.length == 1) {
      final e = changed.entries.single;
      final name = p.dataInfos.where((d) => d.id == e.key).firstOrNull?.fileName;
      ref.recordActivity(p.id, typeOf(e.value), itemId: e.key, itemName: name, detail: e.value?.note);
      return;
    }
    final byType = <ActivityType, int>{};
    for (final m in changed.values) {
      byType.update(typeOf(m), (n) => n + 1, ifAbsent: () => 1);
    }
    for (final e in byType.entries) {
      ref.recordActivity(p.id, e.key, count: e.value);
    }
  }

  /// 여러 항목의 검수 표시를 한 번에 바꿉니다(저장 1번).
  Future<void> setReviewMarks(String projectId, Map<String, ReviewMark?> marks) async {
    final p = _current.where((p) => p.id == projectId).firstOrNull;
    if (p == null || marks.isEmpty) return;
    _recordReview(p, marks);
    var review = p.review;
    for (final e in marks.entries) {
      review = review.set(e.key, e.value, by: _reviewer);
    }
    await _saveReview(p.copyWith(review: review));
  }

  /// 프로젝트와 라벨, 기기에 보관된 데이터 파일을 모두 삭제합니다.
  Future<void> remove(String projectId) async {
    final dataIds = [for (final p in _current.where((p) => p.id == projectId)) ...p.dataInfos.map((d) => d.id)];
    await ref.read(projectUseCasesProvider).deleteProjectFully(projectId);
    await ref.read(activityLogProvider).deleteProject(projectId);
    await _deleteLocalFiles(dataIds);
    state = AsyncData(List.unmodifiable(_current.where((p) => p.id != projectId)));
    ref.invalidate(projectSummaryProvider(projectId));
  }

  Future<void> _deleteLocalFiles(List<String> dataIds) async {
    try {
      await ref.read(localFileStoreProvider).deleteAll(dataIds);
    } catch (e) {
      debugPrint('⚠️ 로컬 데이터 파일 정리 실패: $e');
    }
  }

  /// 설정 파일을 내보내고 경로/URL을 돌려줍니다.
  Future<String> exportConfig(Project project) => ref.read(projectUseCasesProvider).exportConfig(project);

  /// 설정을 내보낸 뒤 공유 시트를 엽니다.
  Future<void> share(Project project) async {
    final pathOrUrl = await exportConfig(project);
    await ref.read(shareHelperProvider).shareText(pathOrUrl);
  }
}

final projectListProvider = AsyncNotifierProvider<ProjectListNotifier, List<Project>>(ProjectListNotifier.new);

/// 프로젝트별 라벨링 진행률 요약. 실패하면 빈 요약을 돌려줍니다.
/// - 목록에 이미 있는 [Project]를 사용하므로 프로젝트마다 목록 전체를 다시 읽지 않습니다(라벨만 조회).
/// - 전체 새로고침은 `ref.invalidate(projectSummaryProvider)`.
final projectSummaryProvider = FutureProvider.family<LabelingSummary, String>((ref, projectId) async {
  ref.watch(storageRevisionProvider);
  final labels = ref.watch(labelRepositoryProvider);
  try {
    final projects = await ref.read(projectListProvider.future);
    final project = projects.where((p) => p.id == projectId).firstOrNull ?? await ref.read(projectRepositoryProvider).findById(projectId);
    if (project == null) return LabelingSummary.empty();
    return LabelingSummary.of(project, await labels.loadAllLabels(projectId));
  } catch (e) {
    debugPrint('❌ Failed to fetch summary for project $projectId: $e');
    return LabelingSummary.empty();
  }
}, retry: (_, __) => null);

// ─────────────────────────────────────────────────────────────────────────────
// 프로젝트 편집기
// ─────────────────────────────────────────────────────────────────────────────

@immutable
class ProjectEditorState {
  final Project project;

  /// 기존 프로젝트 편집이면 true, 새로 만드는 중이면 false.
  final bool isEditing;
  final bool isBusy;

  /// 마지막 편집이 검증/저장에 실패한 이유(성공하면 null).
  final String? error;

  /// 마지막으로 데이터를 넣을 때 이 라벨링 종류에 맞지 않아 건너뛴 파일 수.
  final int skippedByFormat;

  const ProjectEditorState({required this.project, required this.isEditing, this.isBusy = false, this.error, this.skippedByFormat = 0});

  /// 지금 들어 있는 데이터 중 이 라벨링 종류에서 열 수 없는 것.
  List<DataInfo> get incompatibleData => [
    for (final d in project.dataInfos)
      if (!project.mode.accepts(d)) d,
  ];

  ProjectEditorState copyWith({Project? project, bool? isBusy, String? error, bool clearError = false, int? skippedByFormat}) => ProjectEditorState(
    project: project ?? this.project,
    isEditing: isEditing,
    isBusy: isBusy ?? this.isBusy,
    error: clearError ? null : (error ?? this.error),
    skippedByFormat: skippedByFormat ?? this.skippedByFormat,
  );
}

/// 프로젝트 생성/편집 화면 상태. 인자로 편집할 프로젝트(신규면 null)를 받습니다.
///
/// 각 편집은 `EditProjectUseCase`가 검증·저장한 새 스냅샷으로 상태를 교체하고, 목록에도 즉시 반영합니다.
/// 화면을 벗어나면 autoDispose로 정리됩니다.
class ProjectEditorNotifier extends Notifier<ProjectEditorState> {
  ProjectEditorNotifier(this.initial);

  final Project? initial;

  /// 이름 입력은 키 입력마다 저장하지 않고, 입력이 멈춘 뒤 한 번 저장합니다.
  static Duration renameDebounce = const Duration(milliseconds: 400);

  Timer? _renameTimer;
  String? _pendingName;

  /// dispose 시점에는 state를 읽을 수 없으므로 마지막 스냅샷을 따로 보관합니다.
  late Project _latest;

  @override
  ProjectEditorState build() {
    // 화면을 닫을 때 아직 저장되지 않은 이름이 있으면 마저 저장합니다.
    final editor = ref.read(projectUseCasesProvider).editor;
    final list = ref.read(projectListProvider.notifier);
    ref.onDispose(() {
      _renameTimer?.cancel();
      final name = _pendingName;
      if (name == null) return;
      _pendingName = null;
      unawaited(editor.rename(_latest, name).then(list.syncLocal, onError: (Object e) => debugPrint('❌ rename on dispose failed: $e')));
    });

    _latest =
        initial ??
        Project(id: const Uuid().v4(), name: 'New Project', mode: LabelingMode.singleClassification, classes: LabelingMode.singleClassification.defaultClasses);
    return ProjectEditorState(project: _latest, isEditing: initial != null);
  }

  void _setProject(Project project) {
    _latest = project;
    state = state.copyWith(project: project);
  }

  /// 편집을 적용합니다. 검증/저장에 실패하면 예외를 던지지 않고 [ProjectEditorState.error]에 남기고 false를 돌려줍니다.
  /// (UI 콜백·타이머에서 호출되므로 예외가 처리되지 않은 채 흩어지지 않게 합니다.)
  Future<bool> _apply(Future<Project> Function(Project current) edit) async {
    try {
      final updated = await edit(state.project);
      if (!ref.mounted) return true;
      _latest = updated;
      state = state.copyWith(project: updated, clearError: true);
      ref.read(projectListProvider.notifier).syncLocal(updated);
      return true;
    } catch (e) {
      debugPrint('❌ project edit failed: $e');
      if (ref.mounted) state = state.copyWith(error: _messageOf(e));
      return false;
    }
  }

  /// 사용자에게 보여줄 오류 문장(앞의 기호 표시는 뗍니다).
  static String _messageOf(Object e) => (e is ArgumentError ? '${e.message}' : '$e').replaceFirst(RegExp(r'^[❌⚠️\s]+'), '');

  EditProjectUseCase get _editor => ref.read(projectUseCasesProvider).editor;

  /// 화면에는 즉시 반영하고, 저장은 [renameDebounce] 뒤 한 번만 합니다.
  void setName(String name) {
    _setProject(state.project.copyWith(name: name));
    _pendingName = name;
    _renameTimer?.cancel();
    _renameTimer = Timer(renameDebounce, flushPendingName);
  }

  /// 대기 중인 이름 변경을 지금 저장합니다. 성공(또는 대기 없음)이면 true.
  Future<bool> flushPendingName() async {
    _renameTimer?.cancel();
    final name = _pendingName;
    if (name == null) return true;
    _pendingName = null;
    return _apply((p) => _editor.rename(p, name));
  }

  /// 모드를 바꾸면 기존 라벨은 삭제됩니다(EditProjectUseCase 기본 정책).
  Future<bool> setLabelingMode(LabelingMode mode) async {
    if (state.project.mode == mode) return true;
    // 새 프로젝트에서 클래스를 아직 손대지 않았다면 새 모드의 예시 클래스로 바꿉니다.
    final untouched = !state.isEditing && listEquals(state.project.classes, state.project.mode.defaultClasses);
    return _apply((p) async {
      final changed = await _editor.changeMode(p, mode);
      return untouched ? _editor.setClasses(changed, mode.defaultClasses) : changed;
    });
  }

  Future<bool> addClass(String className) async {
    final name = className.trim();
    if (name.isEmpty) return true;
    return _apply((p) => _editor.addClass(p, name));
  }

  Future<bool> editClass(int index, String newName) => _apply((p) => _editor.editClass(p, index, newName));

  Future<bool> removeClass(int index) => _apply((p) => _editor.removeClass(p, index));

  /// 쉼표·줄바꿈으로 구분된 여러 클래스를 한 번에 추가합니다(이미 있는 이름은 건너뜀).
  Future<bool> addClasses(String raw) async {
    final existing = {for (final c in state.project.classes) c.trim().toLowerCase()};
    final added = <String>[];
    for (final part in raw.split(RegExp(r'[,\n\t]'))) {
      final name = part.trim();
      if (name.isEmpty || !existing.add(name.toLowerCase())) continue;
      added.add(name);
    }
    if (added.isEmpty) return true;
    return _apply((p) => _editor.setClasses(p, [...p.classes, ...added]));
  }

  /// 쉼표·줄바꿈으로 구분된 태그를 더합니다(이미 있는 이름은 건너뜀).
  Future<bool> addTags(String raw) async {
    final existing = {for (final t in state.project.tags) t.toLowerCase()};
    final added = [
      for (final part in raw.split(RegExp(r'[,\n\t]')))
        if (part.trim().isNotEmpty && existing.add(part.trim().toLowerCase())) part.trim(),
    ];
    if (added.isEmpty) return true;
    return _apply((p) => _editor.setTags(p, [...p.tags, ...added]));
  }

  Future<bool> removeTag(String tag) => _apply(
    (p) => _editor.setTags(p, [
      for (final t in p.tags)
        if (t != tag) t,
    ]),
  );

  /// 데이터에서 찾은 클래스 후보를 씁니다. 클래스를 아직 손대지 않았으면(모드 예시 그대로이거나 비어 있음) 바꾸고, 아니면 없는 것만 뒤에 붙입니다.
  Future<bool> useSuggestedClasses(List<String> names) async {
    final current = state.project.classes;
    final untouched = current.isEmpty || listEquals(current, state.project.mode.defaultClasses);
    if (untouched) return _apply((p) => _editor.setClasses(p, names));
    return addClasses(names.join('\n'));
  }

  /// 클래스 순서 변경. [newIndex]는 [ReorderableListView.onReorder] 규칙(제거 전 기준)을 따릅니다.
  Future<bool> reorderClass(int oldIndex, int newIndex) async {
    final classes = [...state.project.classes];
    if (oldIndex < 0 || oldIndex >= classes.length) return true;
    if (newIndex > oldIndex) newIndex -= 1;
    if (newIndex == oldIndex) return true;
    classes.insert(newIndex, classes.removeAt(oldIndex));
    return _apply((p) => _editor.setClasses(p, classes));
  }

  /// 저장된 라벨 개수(모드 변경 경고용). 새 프로젝트는 0.
  Future<int> savedLabelCount() async {
    if (!state.isEditing) return 0;
    try {
      return (await ref.read(labelRepositoryProvider).loadLabelMap(state.project.id)).length;
    } catch (_) {
      return 0;
    }
  }

  /// 데이터를 추가합니다. 이 라벨링 종류에서 열 수 없는 형식은 건너뛰고 그 수를 [ProjectEditorState.skippedByFormat]에 남깁니다.
  Future<bool> addDataInfos(List<DataInfo> infos) async => await _addAccepted(infos) >= 0;

  /// 추가한 개수(저장 실패면 -1).
  Future<int> _addAccepted(List<DataInfo> infos) async {
    final mode = state.project.mode;
    final ok = [
      for (final d in infos)
        if (mode.accepts(d)) d,
    ];
    state = state.copyWith(skippedByFormat: infos.length - ok.length);
    if (ok.isEmpty) return 0;
    return await _apply((p) => _editor.addDataInfos(p, ok)) ? ok.length : -1;
  }

  /// 이 라벨링 종류에서 열 수 없는 데이터를 모두 뺍니다. 뺀 개수.
  Future<int> removeIncompatibleData() async {
    final bad = {for (final d in state.incompatibleData) d.id};
    if (bad.isEmpty) return 0;
    final next = [
      for (final d in state.project.dataInfos)
        if (!bad.contains(d.id)) d,
    ];
    if (!await _apply((p) => _editor.setDataInfos(p, next))) return 0;
    try {
      await ref.read(localFileStoreProvider).deleteAll(bad.toList());
    } catch (e) {
      debugPrint('⚠️ 로컬 데이터 파일 삭제 실패: $e');
    }
    return bad.length;
  }

  Future<bool> removeDataInfoAt(int index) async {
    final infos = state.project.dataInfos;
    if (index < 0 || index >= infos.length) return true;
    final id = infos[index].id;
    final ok = await _apply((p) => _editor.removeDataInfoById(p, id));
    if (ok) {
      try {
        await ref.read(localFileStoreProvider).delete(id);
      } catch (e) {
        debugPrint('⚠️ 로컬 데이터 파일 삭제 실패: $e');
      }
    }
    return ok;
  }

  /// 폴더를 연결해 안의 파일을 데이터로 추가합니다(복사하지 않음, 웹: 크롬·엣지).
  /// 추가한 개수를 돌려줍니다. 취소하면 0.
  Future<int> linkFolder() async {
    state = state.copyWith(isBusy: true);
    try {
      final folder = await ref.read(folderAccessProvider).pickFolder();
      if (folder == null) return 0;
      final infos = _folderInfos(folder, {for (final d in state.project.dataInfos) d.filePath});
      return (await _addAccepted(infos)).clamp(0, infos.length);
    } finally {
      if (ref.mounted) state = state.copyWith(isBusy: false);
    }
  }

  static List<DataInfo> _folderInfos(LinkedFolder folder, Set<String?> existing) => [
    for (final rel in folder.files)
      if (existing.add(folderPath(folder.id, rel)))
        DataInfo.create(fileName: '${folder.name}/$rel', filePath: folderPath(folder.id, rel), mimeType: _mimeOf(rel)),
  ];

  /// 끌어다 놓은 파일·폴더를 데이터로 추가합니다. 파일은 기기에 보관하고, 폴더는 복사 없이 연결합니다(크롬·엣지).
  /// 라벨링할 수 없는 파일은 건너뜁니다. 추가한 개수를 돌려줍니다.
  Future<int> addDropped(DroppedItems items) async {
    state = state.copyWith(isBusy: true);
    try {
      final existing = <String?>{for (final d in state.project.dataInfos) d.filePath};
      final infos = <DataInfo>[];
      for (final f in items.files) {
        final mime = _mimeOf(f.name) ?? f.mimeType;
        final usable = (mime?.startsWith('image/') ?? false) || FileTypeX.fromFilename(f.name) != FileType.unsupported;
        if (!usable) continue;
        final type = mime ?? 'application/octet-stream';
        infos.add(DataInfo.create(fileName: f.name, mimeType: type, base64Content: 'data:$type;base64,${base64Encode(f.bytes)}'));
      }
      for (final handle in items.folders) {
        final folder = await ref.read(folderAccessProvider).linkDropped(handle);
        if (folder != null) infos.addAll(_folderInfos(folder, existing));
      }
      if (infos.isEmpty) return 0;
      return (await _addAccepted(infos)).clamp(0, infos.length);
    } finally {
      if (ref.mounted) state = state.copyWith(isBusy: false);
    }
  }

  /// 한 줄에 하나씩(쉼표·공백 구분도 허용) 붙여넣은 http(s) 주소를 데이터로 추가합니다. 추가한 개수.
  Future<int> addUrls(String text) async {
    final existing = {for (final d in state.project.dataInfos) d.filePath};
    final infos = <DataInfo>[];
    for (final raw in text.split(RegExp(r'[\s,]+'))) {
      final uri = Uri.tryParse(raw.trim());
      if (uri == null || !(uri.isScheme('http') || uri.isScheme('https')) || uri.host.isEmpty) continue;
      final url = uri.toString();
      if (!existing.add(url)) continue;
      final last = uri.pathSegments.where((p) => p.isNotEmpty).lastOrNull;
      final name = last ?? uri.host; // pathSegments는 이미 디코딩된 값
      infos.add(DataInfo.create(fileName: name, filePath: url, mimeType: _mimeOf(name)));
    }
    return (await _addAccepted(infos)).clamp(0, infos.length);
  }

  static String? _mimeOf(String name) {
    final ext = name.split('.').last.toLowerCase();
    return switch (ext) {
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'gif' => 'image/gif',
      'webp' => 'image/webp',
      'bmp' => 'image/bmp',
      'json' => 'application/json',
      'csv' => 'text/csv',
      'txt' => 'text/plain',
      'md' => 'text/markdown',
      'jsonl' || 'ndjson' => 'application/x-ndjson',
      _ => null,
    };
  }

  /// 데이터를 모두 지우고, 기기에 보관한 파일도 정리합니다.
  Future<bool> clearDataInfos() async {
    final ids = [for (final d in state.project.dataInfos) d.id];
    if (ids.isEmpty) return true;
    final ok = await _apply((p) => _editor.setDataInfos(p, const []));
    if (ok) {
      try {
        await ref.read(localFileStoreProvider).deleteAll(ids);
      } catch (e) {
        debugPrint('⚠️ 로컬 데이터 파일 삭제 실패: $e');
      }
    }
    return ok;
  }

  /// 이 기기에 내용이 없을 수 있는 데이터(다른 기기·공동 작업 멤버가 고른 파일)를 이 기기의 같은 이름 파일과 연결합니다.
  /// 폴더 연결·URL 데이터는 대상이 아닙니다. 연결한 개수를 돌려줍니다.
  Future<int> relinkFiles() async {
    state = state.copyWith(isBusy: true);
    try {
      final picked = await ref.read(dataInfoPickerProvider).pick();
      if (picked.isEmpty) return 0;
      String key(String name) => name.split(RegExp(r'[\\/]')).last.toLowerCase();
      final byName = <String, DataInfo>{};
      for (final d in state.project.dataInfos) {
        final path = d.filePath ?? '';
        if (parseFolderPath(path) != null || path.startsWith('http://') || path.startsWith('https://')) continue;
        byName.putIfAbsent(key(d.fileName), () => d);
      }
      final files = ref.read(localFileStoreProvider);
      final replaced = <String, DataInfo>{};
      var stored = 0;
      for (final p in picked) {
        final target = byName.remove(key(p.fileName));
        if (target == null) continue;
        final bytes = inlineBytesOf(p);
        if (bytes != null) {
          // 웹: 이 브라우저에 같은 id로 보관
          await files.put(target.id, bytes, mimeType: p.mimeType);
          stored++;
        } else if (p.filePath != null) {
          // 데스크톱: 이 기기의 경로로 바꿈
          replaced[target.id] = target.copyWith(filePath: p.filePath, mimeType: p.mimeType ?? target.mimeType);
        }
      }
      if (replaced.isNotEmpty) {
        final next = [for (final d in state.project.dataInfos) replaced[d.id] ?? d];
        if (!await _apply((p) => _editor.setDataInfos(p, next))) return stored;
      }
      return stored + replaced.length;
    } catch (e, st) {
      debugPrint('❌ relinkFiles error: $e\n$st');
      return 0;
    } finally {
      if (ref.mounted) state = state.copyWith(isBusy: false);
    }
  }

  /// 파일 선택기로 데이터를 고르고 추가합니다. 진행 중에는 [ProjectEditorState.isBusy].
  Future<void> pickAndAddDataInfos() async {
    state = state.copyWith(isBusy: true);
    try {
      final infos = await ref.read(dataInfoPickerProvider).pick(extensions: state.project.mode.acceptedExtensions);
      if (infos.isEmpty) {
        debugPrint('⚠️ picker returned empty. check factory wiring / upload / permissions');
        return;
      }
      await addDataInfos(infos);
    } catch (e, st) {
      debugPrint('❌ pickAndAddDataInfos error: $e\n$st');
    } finally {
      if (ref.mounted) state = state.copyWith(isBusy: false);
    }
  }

  /// 확정: 목록에 반영하고 목록 전체를 저장합니다.
  /// 검증에 실패하면 저장하지 않고 null을 돌려줍니다(이유는 [ProjectEditorState.error]).
  Future<Project?> confirm() async {
    if (!await flushPendingName()) return null;
    final project = state.project;
    try {
      ProjectValidator.validate(project);
    } catch (e) {
      state = state.copyWith(error: _messageOf(e));
      return null;
    }
    await ref.read(projectListProvider.notifier).upsert(project);
    return project;
  }
}

final projectEditorProvider = NotifierProvider.autoDispose.family<ProjectEditorNotifier, ProjectEditorState, Project?>(ProjectEditorNotifier.new);
