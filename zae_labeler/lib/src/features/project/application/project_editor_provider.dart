// lib/src/features/project/application/project_editor_provider.dart
//
// 프로젝트 생성·편집 화면 상태: 이름·종류·클래스·데이터를 고치고 저장합니다.
import 'project_providers.dart' show projectListProvider;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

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
import '../../datasource/datasource.dart' show expandZip, inlineBytesOf, isZipName;
import '../../../core/models/label/label_model_converter.dart';
import '../domain/class_rename.dart';
import '../domain/project_validator.dart';
import 'edit_project_use_case.dart';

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
        // 새 프로젝트: 이름은 비워 두고(화면이 언어에 맞는 기본 이름을 보여 줌), 클래스도 비워 둡니다.
        // 예시 클래스를 미리 채우면 지우지 않고 넘어가 쓰지 않는 클래스가 남기 쉽습니다(화면에서 "예시로 채우기"로 넣을 수 있음).
        Project(id: const Uuid().v4(), name: '', mode: LabelingMode.singleClassification, classes: const []);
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

  EditProjectUseCase get _editor {
    final editor = ref.read(projectUseCasesProvider).editor;
    return state.isEditing ? editor : editor.forDraft;
  }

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
    return _apply((p) => _editor.changeMode(p, mode));
  }

  Future<bool> addClass(String className) async {
    final name = className.trim();
    if (name.isEmpty) return true;
    return _apply((p) => _editor.addClass(p, name));
  }

  Future<bool> editClass(int index, String newName) => _apply((p) => _editor.editClass(p, index, newName));

  /// 클래스 이름을 바꾸고, 이미 붙은 라벨 속 이름도 같이 바꿉니다. 바꾼 라벨 수를 돌려주고 실패하면 -1.
  Future<int> renameClass(int index, String newName) async {
    final classes = state.project.classes;
    if (index < 0 || index >= classes.length) return -1;
    final from = classes[index];
    final to = newName.trim();
    if (to.isEmpty || to == from) return 0;
    if (!await _apply((p) => _editor.editClass(p, index, to))) return -1;
    if (!state.isEditing) return 0;
    try {
      final repo = ref.read(labelRepositoryProvider);
      final all = await repo.loadAllLabels(state.project.id);
      var changed = 0;
      final now = DateTime.now();
      final next = [
        for (final m in all)
          if (payloadUsesClass(LabelModelConverter.toJson(m), from))
            () {
              changed++;
              return LabelModelConverter.fromJson(m.mode, {
                'data_id': m.dataId,
                'data_path': m.dataPath,
                'labeled_at': now.toIso8601String(),
                'label_data': renameClassInPayload(LabelModelConverter.toJson(m), from, to),
              });
            }()
          else
            m,
      ];
      if (changed > 0) await repo.saveAllLabels(state.project.id, next);
      return changed;
    } catch (e) {
      debugPrint('❌ class rename in labels failed: $e');
      return 0;
    }
  }

  /// 이 클래스를 쓰는 저장된 라벨 수(지우기 전 확인용). 새 프로젝트는 0.
  Future<int> labelsUsingClass(String name) async {
    if (!state.isEditing) return 0;
    try {
      final all = await ref.read(labelRepositoryProvider).loadAllLabels(state.project.id);
      return all.where((m) => payloadUsesClass(LabelModelConverter.toJson(m), name)).length;
    } catch (_) {
      return 0;
    }
  }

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

  /// 클래스 순서 변경. [newIndex]는 옮긴 뒤의 최종 위치입니다(`ReorderableListView.onReorderItem` 규칙).
  Future<bool> reorderClass(int oldIndex, int newIndex) async {
    final classes = [...state.project.classes];
    if (oldIndex < 0 || oldIndex >= classes.length) return true;
    newIndex = newIndex.clamp(0, classes.length - 1);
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
      return await _addFolder(folder);
    } finally {
      if (ref.mounted) state = state.copyWith(isBusy: false);
    }
  }

  /// 이미 연결한 폴더(목록 화면에서 고른 폴더 등)를 데이터로 넣습니다. 추가한 개수.
  Future<int> addLinkedFolder(LinkedFolder folder) async {
    state = state.copyWith(isBusy: true);
    try {
      return await _addFolder(folder);
    } finally {
      if (ref.mounted) state = state.copyWith(isBusy: false);
    }
  }

  Future<int> _addFolder(LinkedFolder folder) async {
    final infos = _folderInfos(folder, {for (final d in state.project.dataInfos) d.filePath});
    final added = (await _addAccepted(infos)).clamp(0, infos.length);
    if (added > 0) await _autoName(folder.name);
    return added;
  }

  /// 새 프로젝트의 이름이 비어 있으면 처음 넣은 폴더(또는 ZIP) 이름으로 채웁니다.
  Future<void> _autoName(String candidate) async {
    final name = candidate.trim();
    if (state.isEditing || name.isEmpty || state.project.name.trim().isNotEmpty || _pendingName != null) return;
    await _apply((p) => _editor.rename(p, name));
  }

  /// 파일 이름에서 확장자를 뗀 이름(`animals.zip` → animals).
  static String _stem(String name) {
    final base = name.split(RegExp(r'[\\/]')).last;
    final dot = base.lastIndexOf('.');
    return dot > 0 ? base.substring(0, dot) : base;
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
      String? nameHint;
      for (final f in items.files) {
        if (isZipName(f.name)) {
          infos.addAll(_zipInfos(f.bytes));
          nameHint ??= _stem(f.name);
          continue;
        }
        final mime = _mimeOf(f.name) ?? f.mimeType;
        final usable = (mime?.startsWith('image/') ?? false) || FileTypeX.fromFilename(f.name) != FileType.unsupported;
        if (!usable) continue;
        final type = mime ?? 'application/octet-stream';
        infos.add(DataInfo.create(fileName: f.name, mimeType: type, base64Content: 'data:$type;base64,${base64Encode(f.bytes)}'));
      }
      for (final handle in items.folders) {
        final folder = await ref.read(folderAccessProvider).linkDropped(handle);
        if (folder == null) continue;
        infos.addAll(_folderInfos(folder, existing));
        nameHint = folder.name; // 폴더 이름을 ZIP 이름보다 먼저 씁니다
      }
      if (infos.isEmpty) return 0;
      final added = (await _addAccepted(infos)).clamp(0, infos.length);
      if (added > 0 && nameHint != null) await _autoName(nameHint);
      return added;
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

  /// ZIP 안의 읽을 수 있는 파일(이미지·텍스트·CSV·JSON)을 데이터로 만듭니다. 깨진 ZIP이면 빈 목록.
  static List<DataInfo> _zipInfos(Uint8List bytes) {
    try {
      return [
        for (final e in expandZip(bytes, accept: (n) => FileTypeX.fromFilename(n) != FileType.unsupported))
          if (_mimeOf(e.name) case final type?) DataInfo.create(fileName: e.path, mimeType: type, base64Content: 'data:$type;base64,${base64Encode(e.bytes)}'),
      ];
    } on FormatException catch (e) {
      debugPrint('⚠️ ZIP 읽기 실패: $e');
      return const [];
    }
  }

  static String? _mimeOf(String name) {
    final ext = name.split('.').last.toLowerCase();
    return switch (ext) {
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'gif' => 'image/gif',
      'webp' => 'image/webp',
      'bmp' => 'image/bmp',
      'avif' => 'image/avif',
      'tif' || 'tiff' => 'image/tiff',
      'json' => 'application/json',
      'csv' => 'text/csv',
      'tsv' => 'text/tab-separated-values',
      'zip' => 'application/zip',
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
      final picked = await ref.read(dataInfoPickerProvider).pick(extensions: [...state.project.mode.acceptedExtensions, 'zip']);
      if (picked.isEmpty) return;
      await _addPicked(picked);
    } catch (e, st) {
      debugPrint('❌ pickAndAddDataInfos error: $e\n$st');
    } finally {
      if (ref.mounted) state = state.copyWith(isBusy: false);
    }
  }

  /// 이미 고른 파일(목록 화면에서 고른 파일 등)을 넣습니다. ZIP은 풀어서 넣습니다. 추가한 개수.
  Future<int> addPickedFiles(List<DataInfo> picked) async {
    state = state.copyWith(isBusy: true);
    try {
      return await _addPicked(picked);
    } catch (e, st) {
      debugPrint('❌ addPickedFiles error: $e\n$st');
      return 0;
    } finally {
      if (ref.mounted) state = state.copyWith(isBusy: false);
    }
  }

  Future<int> _addPicked(List<DataInfo> picked) async {
    final infos = <DataInfo>[];
    String? nameHint;
    for (final d in picked) {
      if (!isZipName(d.fileName)) {
        infos.add(d);
        continue;
      }
      final bytes = inlineBytesOf(d) ?? await ref.read(switchableStorageProvider).readDataBytes(d);
      infos.addAll(_zipInfos(bytes));
      nameHint ??= _stem(d.fileName);
    }
    // 데스크톱: 고른 폴더의 파일은 같은 상위 폴더를 가집니다.
    nameHint ??= _commonFolder(picked);
    if (infos.isEmpty) return 0;
    final added = (await _addAccepted(infos)).clamp(0, infos.length);
    if (added > 0 && nameHint != null) await _autoName(nameHint);
    return added;
  }

  /// 모든 파일이 같은 폴더 안에 있으면 그 폴더 이름(데스크톱 경로 기준). 아니면 null.
  static String? _commonFolder(List<DataInfo> picked) {
    String? common;
    for (final d in picked) {
      final path = d.filePath;
      if (path == null || path.startsWith('http')) return null;
      final parts = path.split(RegExp(r'[\\/]')).where((s) => s.isNotEmpty).toList();
      if (parts.length < 2) return null;
      final parent = parts[parts.length - 2];
      if (common != null && common != parent) return null;
      common = parent;
    }
    return common;
  }

  /// 확정: 목록에 반영하고 목록 전체를 저장합니다.
  /// 검증에 실패하면 저장하지 않고 null을 돌려줍니다(이유는 [ProjectEditorState.error]).
  /// [defaultName]: 이름을 비워 뒀을 때 쓸 이름(화면 언어에 맞춘 "새 프로젝트").
  Future<Project?> confirm({String? defaultName}) async {
    if (defaultName != null && state.project.name.trim().isEmpty) setName(defaultName);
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
