// lib/src/features/cloud/data/data_drive.dart
//
// 데이터 파일 보관소: 사용자 Google Drive(웹·데스크톱 앱, `drive.file` 권한).
// - 같은 Google Cloud 프로젝트의 웹·데스크톱 클라이언트는 `drive.file`로 서로 올린 파일을 함께 봅니다.
// - 개인 프로젝트: 내 Drive "ZAE Labeler/<프로젝트>" 폴더에 올리고, 다른 기기에서 받습니다.
// - 공동 작업: 소유자 Drive 폴더를 멤버 이메일(보기)로 공유하거나, 소유자가 켜면 "링크가 있는 사람 보기"로 엽니다.
//   이메일 공유는 멤버가 피커로 파일을 한 번 골라야 앱이 읽을 수 있습니다(`drive.file` 규칙).
// 테스트는 [DataDrive]를 메모리 구현으로 바꿉니다.

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datasource/datasource.dart';

abstract class DataDrive {
  /// 이 기기에서 쓸 수 있는지(웹·데스크톱 앱 + 운영자 설정)
  bool get available;

  /// 공유받은 폴더에서 파일 고르기(Google Picker, 웹 전용)까지 되는지. 공동 작업 데이터 공유에 필요합니다.
  bool get canPick;

  /// Google 스크립트를 미리 불러옵니다(버튼을 누르기 전에 불러 둬야 팝업이 막히지 않음).
  Future<void> prepare();

  /// Google 계정을 연결합니다(필요하면 팝업). 버튼 처리 안에서 다른 await 없이 바로 불러야 합니다.
  /// 연결한 계정 이메일.
  Future<String> connect();

  /// 이미 연결해 둔 계정 이메일(없으면 null)
  String? get email;

  /// 내 Drive의 프로젝트 폴더(없으면 만듦)
  Future<String> projectFolder(String projectId, String projectName);

  /// 폴더 안 데이터 파일 중 내가 읽을 수 있는 것(dataId → 파일). [public]이면 로그인 없이(링크 공유 폴더).
  Future<Map<String, DriveEntry>> list(String folderId, {bool public = false});

  /// 파일을 올립니다(같은 dataId가 있으면 [replaceFileId]로 내용만 바꿈).
  Future<String> upload(String folderId, {required String dataId, required String fileName, required Uint8List bytes, String? mimeType, String? replaceFileId});

  Future<Uint8List> download(String fileId, {bool public = false});

  /// 공유받은 폴더에서 파일을 고릅니다(앱이 읽을 수 있게 됨). 닫으면 null.
  Future<List<DriveEntry>?> pickFrom(String folderId, {String? locale});

  /// 폴더를 이 이메일에 보기 권한으로 공유합니다.
  Future<void> shareWith(String folderId, String email);

  /// "링크가 있는 사람 보기"를 켜거나 끕니다.
  Future<void> setPublic(String folderId, bool on);
}

/// 파일 하나 최대 크기(브라우저 메모리에 한 번에 담아 올리므로)
const driveDataMaxFileBytes = 100 * 1024 * 1024;

class GoogleDataDrive implements DataDrive {
  GoogleDataDrive({required this.config, required this.gateway, DriveFilesApi? api}) : api = api ?? DriveFilesApi(apiKey: config.apiKey);

  final DriveConfig config;
  final DriveGateway gateway;
  final DriveFilesApi api;

  String? _token;
  DateTime? _tokenAt;
  String? _email;

  @override
  bool get available => gateway.supported && config.ready;

  @override
  bool get canPick => kIsWeb && available;

  @override
  String? get email => _fresh ? _email : null;

  bool get _fresh => _token != null && _tokenAt != null && DateTime.now().difference(_tokenAt!) < const Duration(minutes: 50);

  String get _t => _fresh ? _token! : throw const DriveException(DriveProblem.noPermission, 'not connected');

  @override
  Future<void> prepare() => gateway.prepare(clientId: config.clientId);

  @override
  Future<String> connect() async {
    if (_fresh && _email != null) return _email!;
    if (!_fresh) {
      // 팝업이 막히지 않도록 다른 await보다 먼저 요청합니다.
      _token = await gateway.requestToken();
      _tokenAt = DateTime.now();
    }
    return _email = await api.myEmail(_token!);
  }

  @override
  Future<String> projectFolder(String projectId, String projectName) => api.ensureProjectFolder(_t, projectId: projectId, projectName: projectName);

  @override
  Future<Map<String, DriveEntry>> list(String folderId, {bool public = false}) => api.list(folderId, token: public ? null : _t);

  @override
  Future<String> upload(
    String folderId, {
    required String dataId,
    required String fileName,
    required Uint8List bytes,
    String? mimeType,
    String? replaceFileId,
  }) => api.upload(_t, folderId, dataId: dataId, fileName: fileName, bytes: bytes, mimeType: mimeType, replaceFileId: replaceFileId);

  @override
  Future<Uint8List> download(String fileId, {bool public = false}) => api.download(fileId, token: public ? null : _t);

  @override
  Future<List<DriveEntry>?> pickFrom(String folderId, {String? locale}) async {
    final picked = await gateway.pick(token: _t, apiKey: config.apiKey, appId: config.appId, mimeTypes: const [], locale: locale, parentId: folderId);
    if (picked == null) return null;
    return [
      for (final f in picked)
        if (driveDataIdOf(f.name) case final id?) DriveEntry(fileId: f.id, dataId: id, name: f.name, size: f.size),
    ];
  }

  @override
  Future<void> shareWith(String folderId, String email) => api.shareWith(_t, folderId, email);

  @override
  Future<void> setPublic(String folderId, bool on) => api.setPublic(_t, folderId, on);
}

final dataDriveProvider = Provider<DataDrive>((ref) => GoogleDataDrive(config: ref.watch(driveConfigProvider), gateway: ref.watch(driveGatewayProvider)));
