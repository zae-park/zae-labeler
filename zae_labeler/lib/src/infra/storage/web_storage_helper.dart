// lib/src/infra/storage/web_storage_helper.dart
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;

import 'package:archive/archive.dart';

import 'interface_storage_helper.dart';
import '../web/browser.dart' as browser;
import '../files/local_file_store_factory.dart';
import '../folder/folder_access.dart';

import 'package:idb_shim/idb_browser.dart' show idbFactoryBrowser;

import 'local_label_store.dart';
import 'web_local_store.dart';
import '../../core/models/project/project_model.dart';
import '../../core/models/data/data_info.dart';
import '../../core/models/label/label_model.dart';

/// Web(브라우저) 환경용 StorageHelper 구현.
///
/// - 옵션 A(현 적용): 프로젝트 저장/다운로드/레지스트리 저장 시
///   DataInfo를 `{id,fileName,filePath,mimeType}`만 남기는 슬림화로 직렬화한다.
///   즉, base64/objectUrl 같은 휘발 값은 저장 시 제거되며, 재로딩 가능성을 위해
///   http(s) `filePath`와 `mimeType`은 반드시 보존한다.
///
/// - 옵션 B(문서화): 프로젝트 도큐먼트를 최소화하고,
///   `users/{uid}/projects/{projectId}/metadata/dataIndex` 같은 별도 문서에
///   `{ data_id: {filePath, mimeType} }` 형태로 저장한 뒤,
///   로드 시 해당 맵을 읽어 `DataInfo.copyWith(filePath, mimeType)`로 합성하는 전략도 가능.
///   대규모 프로젝트에서 문서 크기를 더 줄이고 확장 메타를 점진적으로 늘리기 좋다.
class StorageHelperImpl implements StorageHelperInterface {
  /// [local]을 주지 않으면 브라우저 IndexedDB를 쓰고(예전 localStorage 데이터는 첫 접근 때 옮김),
  /// IndexedDB를 쓸 수 없으면 localStorage로 동작합니다.
  StorageHelperImpl({LocalFileStore? files, WebLocalStore? local})
    : _files = files ?? defaultLocalFileStore,
      _localStore = local == null ? null : Future.value(local);

  /// 프로젝트 목록·라벨이 있는 로컬 저장소. 처음 필요할 때 한 번 엽니다.
  Future<WebLocalStore>? _localStore;
  Future<WebLocalStore> get _store => _localStore ??= _open();

  Future<WebLocalStore> _open() {
    // 처음 저장소를 열 때 한 번, 데이터를 지우지 말아 달라고 브라우저에 요청합니다(결과와 상관없이 진행).
    browser.requestPersistentStorage().then((ok) => debugPrint('[WebStorage] persistent storage: $ok'));
    return openWebLocalStore(
      idb: IdbWebLocalStore(idbFactoryBrowser),
      fallback: KeyValueWebLocalStore(LocalStorageBackend(), prefix: _kPrefix),
    );
  }

  /// 데이터 파일 원본이 보관된 브라우저 IndexedDB (로컬 우선)
  final LocalFileStore _files;

  // Blob URL 해제 관리를 위한 내부 캐시
  final Set<String> _blobUrls = <String>{};

  // ==============================
  // 📌 Keys & Utils
  // ==============================

  static const _kPrefix = 'zae_labeler:';

  // ==============================
  // 📌 Project Configuration IO
  // ==============================

  @override
  Future<void> saveProjectConfig(List<Project> projects) async {
    // 설계도 스냅샷: 라벨/대용량 제외 권장
    final list = projects.map((p) {
      final j = p.toJson(includeLabels: false);
      // ✅ 옵션 A: 재로딩 가능성을 위해 DataInfo 슬림화({id,fileName,filePath,mimeType}) 적용
      j['dataInfos'] = (j['dataInfos'] as List).map((e) => DataInfo.fromJson((e as Map).cast<String, dynamic>()).toSlimJson()).toList();
      return j;
    }).toList();
    await (await _store).saveConfigSnapshot(list);
  }

  @override
  Future<List<Project>> loadProjectFromConfig(String projectConfig) async {
    // 인자로 받은 문자열(JSON)을 파싱하여 복원
    try {
      final data = jsonDecode(projectConfig);
      final list = (data as List).cast<Map<String, dynamic>>();
      return list.map(Project.fromJson).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<String> downloadProjectConfig(Project project) async {
    // 라벨은 넘겨받은 것(있을 때)만 포함 + DataInfo 슬림화
    final j = project.toJson(includeLabels: project.labels.isNotEmpty);
    j['dataInfos'] = (j['dataInfos'] as List).map((e) => DataInfo.fromJson((e as Map).cast<String, dynamic>()).toSlimJson()).toList();

    browser.downloadText(jsonEncode(j), '${project.name}_config.json', mimeType: 'application/json');
    return '${project.name}_config.json';
  }

  // ==============================
  // 📌 Project List Management
  // ==============================

  @override
  Future<void> saveProjectList(List<Project> projects) async {
    // ✅ 옵션 A: 레지스트리에도 슬림화된 DataInfo만 저장
    final list = projects.map((p) {
      final j = p.toJson(includeLabels: false);
      j['dataInfos'] = (j['dataInfos'] as List).map((e) => DataInfo.fromJson((e as Map).cast<String, dynamic>()).toSlimJson()).toList();
      return j;
    }).toList();
    await (await _store).saveRegistry(list);
  }

  /// 로컬 레지스트리는 목록 하나로 저장되므로, 해당 항목만 교체해 다시 씁니다.
  @override
  Future<void> saveProject(Project project) async {
    final list = await loadProjectList();
    final i = list.indexWhere((p) => p.id == project.id);
    i < 0 ? list.add(project) : list[i] = project;
    await saveProjectList(list);
  }

  @override
  Future<List<Project>> loadProjectList() async {
    final list = await (await _store).loadRegistry();
    if (list == null) return [];
    return list.map((e) => Project.fromJson((e as Map).cast<String, dynamic>())).toList();
  }

  // ==============================
  // 📌 Label IO (항목별 저장)
  // ==============================

  // 라벨은 항목별로 저장합니다(IndexedDB 키 `{projectId}/{dataId}`).

  static Map<String, dynamic> _entryOf(String dataId, String? dataPath, LabelModel m) => <String, dynamic>{
    'data_id': dataId,
    'data_path': dataPath,
    'mode': m.mode.name,
    'labeled_at': m.labeledAt.toIso8601String(),
    'label_data': LabelModelConverter.toJson(m),
  };

  static LabelModel _modelOf(Map<String, dynamic> entry, LabelingMode fallback) {
    final modeName = entry['mode'];
    final mode = modeName is String ? LabelingMode.values.firstWhere((m) => m.name == modeName, orElse: () => fallback) : fallback;
    return LabelModelConverter.fromJson(mode, entry);
  }

  @override
  Future<void> saveLabelData(String projectId, String dataId, String dataPath, LabelModel labelModel) async {
    await (await _store).saveLabel(projectId, _entryOf(dataId, dataPath, labelModel));
  }

  @override
  Future<LabelModel> loadLabelData(String projectId, String dataId, String dataPath, LabelingMode modeHint) async {
    final entry = await (await _store).loadLabel(projectId, dataId);
    return entry == null ? LabelModelFactory.createNew(modeHint, dataId: dataId) : _modelOf(entry, modeHint);
  }

  @override
  Future<void> saveAllLabels(String projectId, List<LabelModel> labels) async {
    await (await _store).replaceAllLabels(projectId, [for (final m in labels) _entryOf(m.dataId, m.dataPath, m)]);
  }

  @override
  Future<List<LabelModel>> loadAllLabelModels(String projectId) async {
    return [for (final e in await (await _store).loadAllLabels(projectId)) _modelOf(e, LabelingMode.singleClassification)];
  }

  @override
  Future<void> deleteProjectLabels(String projectId) async {
    await (await _store).deleteAllLabels(projectId);
  }

  @override
  Future<void> deleteProject(String projectId) async {
    await deleteProjectLabels(projectId);
    // 프로젝트 목록에서의 제거는 호출 측이 목록을 다시 저장(saveProjectList)하며 처리합니다.
  }

  // ==============================
  // 📌 Label Data Import/Export
  // ==============================

  @override
  Future<String> exportAllLabels(Project project, List<LabelModel> labels, List<DataInfo> fileDataList) async {
    final archive = Archive();

    // 1) 원본 파일: base64 우선, 없으면 http(s)로 fetch하여 포함 (CORS/인증 실패 시 생략)
    for (final info in fileDataList) {
      Uint8List? bytes;
      final b64 = info.base64Content?.trim();
      if (b64 != null && b64.isNotEmpty) {
        final raw = b64.contains(',') ? b64.split(',').last : b64;
        bytes = Uint8List.fromList(base64Decode(raw));
      } else if (info.filePath != null && info.filePath!.startsWith('http')) {
        try {
          final resp = await http.get(Uri.parse(info.filePath!));
          if (resp.statusCode == 200) bytes = resp.bodyBytes;
        } catch (_) {
          // CORS/인증 등으로 실패하면 포함하지 않음
        }
      }
      bytes ??= await _files.get(info.id); // 브라우저에 보관된 원본(로컬 우선)
      if (bytes != null) archive.addFile(ArchiveFile(info.fileName, bytes.length, bytes));
    }

    // 2) labels.json (표준 래퍼)
    final entries = labels
        .map(
          (m) => <String, dynamic>{
            'data_id': m.dataId,
            'data_path': m.dataPath,
            'labeled_at': m.labeledAt.toIso8601String(),
            'mode': m.mode.name,
            'label_data': LabelModelConverter.toJson(m),
          },
        )
        .toList();
    final jsonBytes = utf8.encode(jsonEncode(entries));
    archive.addFile(ArchiveFile('labels.json', jsonBytes.length, jsonBytes)); // 길이는 문자 수가 아니라 바이트 수

    // 3) ZIP → 브라우저 다운로드 트리거
    final zip = ZipEncoder().encode(archive);
    browser.downloadBytes(Uint8List.fromList(zip), '${project.name}_labels.zip', mimeType: 'application/zip');
    return '${project.name}_labels.zip';
  }

  @override
  Future<List<LabelModel>> importAllLabels() async {
    final text = await browser.pickTextFile(accept: '.json,application/json');
    if (text == null) return const [];
    final list = (jsonDecode(text) as List).cast<Map<String, dynamic>>();

    final models = <LabelModel>[];
    for (final e in list) {
      final modeName = e['mode'] as String?;
      final mode = modeName != null
          ? LabelingMode.values.firstWhere((m) => m.name == modeName, orElse: () => LabelingMode.singleClassification)
          : LabelingMode.singleClassification;
      // ✅ 래퍼 전체 전달
      models.add(LabelModelConverter.fromJson(mode, e));
    }
    return models;
  }

  // ==============================
  // 📌 Data Read
  // ==============================

  /// Web: base64Content 우선 → http(s) URL(옵션) → 그 외는 미지원
  @override
  Future<Uint8List> readDataBytes(DataInfo info) async {
    final b64 = info.base64Content?.trim();
    if (b64 != null && b64.isNotEmpty) {
      // data:<mime>;base64,XXXXX 형태와 순수 base64 모두 허용
      final raw = b64.contains(',') ? b64.split(',').last : b64;
      return Uint8List.fromList(base64Decode(raw));
    }

    final path = info.filePath?.trim();
    if (parseFolderPath(path) case (final folderId, final rel)) {
      final bytes = await defaultFolderAccess.readFile(folderId, rel);
      if (bytes != null) return bytes;
    }
    if (path != null && path.startsWith('http')) {
      final resp = await http.get(Uri.parse(path));
      if (resp.statusCode == 200) return resp.bodyBytes;
      throw StateError('HTTP ${resp.statusCode} while fetching $path');
    }

    final local = await _files.get(info.id);
    if (local != null) return local;

    throw StateError('No content for ${info.fileName}: no base64, no http(s) URL and nothing stored in this browser.');
  }

  /// Web: 바이트 → Blob → Object URL. 이미 objectUrl이 있으면 그대로 사용.
  @override
  Future<String?> ensureLocalObjectUrl(DataInfo info) async {
    if (info.objectUrl != null && info.objectUrl!.isNotEmpty) {
      return info.objectUrl;
    }
    final bytes = await readDataBytes(info);
    final url = browser.createObjectUrl(bytes, mimeType: info.mimeType);
    _blobUrls.add(url);
    return url;
  }

  /// Web: Blob URL 해제
  @override
  Future<void> revokeLocalObjectUrl(String url) async {
    if (_blobUrls.remove(url)) {
      browser.revokeObjectUrl(url);
    }
  }

  // ==============================
  // 📌 Cache Management
  // ==============================

  @override
  Future<void> clearAllCache() async {
    for (final url in _blobUrls) {
      browser.revokeObjectUrl(url);
    }
    _blobUrls.clear();
  }
}

/// 브라우저 `window.localStorage` 위의 [KeyValueBackend] (예전 데이터 읽기·IndexedDB를 못 쓸 때의 폴백).
class LocalStorageBackend implements KeyValueBackend {
  @override
  String? get(String key) => browser.BrowserStorage.get(key);

  @override
  void set(String key, String value) => browser.BrowserStorage.set(key, value);

  @override
  void remove(String key) => browser.BrowserStorage.remove(key);

  @override
  Iterable<String> get keys => browser.BrowserStorage.keys;
}
