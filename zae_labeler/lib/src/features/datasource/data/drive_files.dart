// lib/src/features/datasource/data/drive_files.dart
//
// 데이터 파일을 사용자 Google Drive에 보관하기(Drive REST API v3).
// - 내 Drive의 "ZAE Labeler/<프로젝트 이름>" 폴더에 `<dataId>__<파일 이름>`으로 올립니다.
// - `drive.file` 권한이라 앱이 만든 파일(과 사용자가 피커로 고른 파일)만 보입니다.
//   같은 Google 계정이면 다른 기기에서도 그대로 보입니다.
// - 공동 작업: 폴더를 멤버 이메일로 공유하거나(멤버는 피커로 파일을 한 번 골라야 읽힘),
//   "링크가 있는 사람 보기"로 열면 멤버가 로그인 없이 API 키로 받습니다.
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'drive_gateway.dart';

/// Drive 폴더 안의 데이터 파일 하나
class DriveEntry {
  final String fileId;
  final String dataId;
  final String name;
  final int size;
  const DriveEntry({required this.fileId, required this.dataId, required this.name, this.size = 0});
}

/// 파일 이름 `<dataId>__<원래 이름>`에서 dataId(형식이 아니면 null)
String? driveDataIdOf(String name) {
  final i = name.indexOf('__');
  return i <= 0 ? null : name.substring(0, i);
}

/// Drive API 오류 응답 → 원인(drive_import.dart와 같은 규칙)
DriveProblem driveFilesProblemOf(int status, String body) {
  var reason = '';
  try {
    final j = jsonDecode(body);
    final err = j is Map ? j['error'] : null;
    final errs = err is Map ? err['errors'] : null;
    if (errs is List && errs.isNotEmpty) reason = '${(errs.first as Map)['reason'] ?? ''}';
    if (reason.isEmpty && err is Map) reason = '${err['status'] ?? ''}';
  } catch (_) {}
  if (status == 401) return DriveProblem.noPermission;
  if (status == 429 || reason == 'rateLimitExceeded' || reason == 'userRateLimitExceeded') return DriveProblem.rateLimited;
  if (status == 403) {
    if (reason == 'accessNotConfigured' || reason == 'SERVICE_DISABLED' || body.contains('has not been used in project')) return DriveProblem.apiDisabled;
    if (reason == 'storageQuotaExceeded') return DriveProblem.quotaExceeded;
    return DriveProblem.noPermission;
  }
  if (status == 404) return DriveProblem.notFound;
  return DriveProblem.network;
}

class DriveFilesApi {
  final http.Client client;

  /// 공개(링크 공유) 폴더를 로그인 없이 읽을 때 쓰는 브라우저 API 키
  final String apiKey;

  DriveFilesApi({http.Client? client, this.apiKey = ''}) : client = client ?? http.Client();

  static const folderMime = 'application/vnd.google-apps.folder';
  static const rootName = 'ZAE Labeler';

  /// 앱이 만든 폴더를 찾는 표시(appProperties)
  static const _rootKey = 'zaeRoot';
  static const _projectKey = 'zaeProject';

  Map<String, String> _auth(String token) => {'Authorization': 'Bearer $token'};

  Never _fail(http.Response r) => throw DriveException(driveFilesProblemOf(r.statusCode, utf8.decode(r.bodyBytes, allowMalformed: true)), '${r.statusCode}');

  Future<http.Response> _send(Future<http.Response> Function() call) async {
    try {
      return await call().timeout(const Duration(minutes: 3));
    } on DriveException {
      rethrow;
    } catch (e) {
      throw DriveException(DriveProblem.network, '$e');
    }
  }

  Uri _files([Map<String, String>? q]) => Uri.https('www.googleapis.com', '/drive/v3/files', q);

  Future<String?> _findFolder(String token, String query) async {
    final r = await _send(
      () => client.get(_files({'q': "mimeType='$folderMime' and trashed=false and $query", 'fields': 'files(id)', 'pageSize': '1'}), headers: _auth(token)),
    );
    if (r.statusCode != 200) _fail(r);
    final files = (jsonDecode(r.body) as Map)['files'] as List? ?? const [];
    return files.isEmpty ? null : '${(files.first as Map)['id']}';
  }

  Future<String> _createFolder(String token, String name, {String? parent, required Map<String, String> props}) async {
    final r = await _send(
      () => client.post(
        _files({'fields': 'id'}),
        headers: {..._auth(token), 'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'mimeType': folderMime,
          'parents': ?(parent == null ? null : [parent]),
          'appProperties': props,
        }),
      ),
    );
    if (r.statusCode != 200) _fail(r);
    return '${(jsonDecode(r.body) as Map)['id']}';
  }

  /// 프로젝트 폴더(없으면 "ZAE Labeler" 아래에 만듦). 같은 계정이면 기기가 달라도 같은 폴더를 찾습니다.
  Future<String> ensureProjectFolder(String token, {required String projectId, required String projectName}) async {
    final found = await _findFolder(token, "appProperties has { key='$_projectKey' and value='$projectId' }");
    if (found != null) return found;
    final root =
        await _findFolder(token, "appProperties has { key='$_rootKey' and value='1' }") ?? await _createFolder(token, rootName, props: {_rootKey: '1'});
    final name = projectName.trim().isEmpty ? projectId : projectName.trim();
    return _createFolder(token, name, parent: root, props: {_projectKey: projectId});
  }

  /// 폴더 안 데이터 파일(dataId → 파일). 내가 읽을 수 있는 것만 나옵니다.
  /// [token]이 없으면 API 키로 읽습니다(링크 공유된 폴더).
  Future<Map<String, DriveEntry>> list(String folderId, {String? token}) async {
    final out = <String, DriveEntry>{};
    String? page;
    do {
      final q = {
        'q': "'$folderId' in parents and trashed=false and mimeType != '$folderMime'",
        'fields': 'nextPageToken,files(id,name,size)',
        'pageSize': '1000',
        'pageToken': ?page,
        if (token == null) 'key': apiKey,
      };
      final r = await _send(() => client.get(_files(q), headers: token == null ? null : _auth(token)));
      if (r.statusCode != 200) _fail(r);
      final j = jsonDecode(r.body) as Map;
      for (final f in (j['files'] as List? ?? const []).cast<Map>()) {
        final name = '${f['name']}';
        final dataId = driveDataIdOf(name);
        if (dataId == null) continue;
        out[dataId] = DriveEntry(fileId: '${f['id']}', dataId: dataId, name: name, size: int.tryParse('${f['size'] ?? ''}') ?? 0);
      }
      page = j['nextPageToken'] as String?;
    } while (page != null);
    return out;
  }

  /// 파일 하나를 올립니다(같은 dataId 파일이 있으면 [replaceFileId]로 내용만 바꿈). 파일 id.
  Future<String> upload(
    String token,
    String folderId, {
    required String dataId,
    required String fileName,
    required Uint8List bytes,
    String? mimeType,
    String? replaceFileId,
  }) async {
    const boundary = 'zae-labeler-upload-boundary';
    final meta = replaceFileId == null
        ? {
            'name': '${dataId}__${fileName.split(RegExp(r'[\\/]')).last}',
            'parents': [folderId],
          }
        : <String, Object>{};
    final body = BytesBuilder(copy: false)
      ..add(utf8.encode('--$boundary\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n${jsonEncode(meta)}\r\n'))
      ..add(utf8.encode('--$boundary\r\nContent-Type: ${mimeType ?? 'application/octet-stream'}\r\n\r\n'))
      ..add(bytes)
      ..add(utf8.encode('\r\n--$boundary--'));
    final uri = Uri.https('www.googleapis.com', '/upload/drive/v3/files${replaceFileId == null ? '' : '/$replaceFileId'}', {
      'uploadType': 'multipart',
      'fields': 'id',
    });
    final headers = {..._auth(token), 'Content-Type': 'multipart/related; boundary=$boundary'};
    final data = body.takeBytes();
    final r = await _send(() => replaceFileId == null ? client.post(uri, headers: headers, body: data) : client.patch(uri, headers: headers, body: data));
    if (r.statusCode != 200) _fail(r);
    return '${(jsonDecode(r.body) as Map)['id']}';
  }

  /// 파일 내용을 받습니다. [token]이 없으면 API 키로(링크 공유된 파일).
  Future<Uint8List> download(String fileId, {String? token}) async {
    final uri = _filesMedia(fileId, token == null ? apiKey : null);
    final r = await _send(() => client.get(uri, headers: token == null ? null : _auth(token)));
    if (r.statusCode != 200) _fail(r);
    return r.bodyBytes;
  }

  Uri _filesMedia(String fileId, String? key) => Uri.https('www.googleapis.com', '/drive/v3/files/$fileId', {'alt': 'media', 'key': ?key});

  /// 폴더를 이 이메일과 보기 권한으로 공유합니다(알림 메일은 보내지 않음: 앱이 안내).
  Future<void> shareWith(String token, String folderId, String email) async {
    final r = await _send(
      () => client.post(
        Uri.https('www.googleapis.com', '/drive/v3/files/$folderId/permissions', {'sendNotificationEmail': 'false', 'fields': 'id'}),
        headers: {..._auth(token), 'Content-Type': 'application/json'},
        body: jsonEncode({'type': 'user', 'role': 'reader', 'emailAddress': email}),
      ),
    );
    if (r.statusCode != 200) _fail(r);
  }

  /// "링크가 있는 사람 보기"를 켜거나 끕니다.
  Future<void> setPublic(String token, String folderId, bool on) async {
    final perms = Uri.https('www.googleapis.com', '/drive/v3/files/$folderId/permissions');
    if (on) {
      final r = await _send(
        () => client.post(
          perms.replace(queryParameters: {'fields': 'id'}),
          headers: {..._auth(token), 'Content-Type': 'application/json'},
          body: jsonEncode({'type': 'anyone', 'role': 'reader'}),
        ),
      );
      if (r.statusCode != 200) _fail(r);
      return;
    }
    final r = await _send(() => client.get(perms.replace(queryParameters: {'fields': 'permissions(id,type)'}), headers: _auth(token)));
    if (r.statusCode != 200) _fail(r);
    for (final p in ((jsonDecode(r.body) as Map)['permissions'] as List? ?? const []).cast<Map>()) {
      if (p['type'] != 'anyone') continue;
      final d = await _send(() => client.delete(Uri.https('www.googleapis.com', '/drive/v3/files/$folderId/permissions/${p['id']}'), headers: _auth(token)));
      if (d.statusCode != 204 && d.statusCode != 200) _fail(d);
    }
  }
}

extension DriveFilesAbout on DriveFilesApi {
  /// 연결한 Google 계정 이메일(공동 작업 폴더 공유에 씀)
  Future<String> myEmail(String token) async {
    final r = await _send(() => client.get(Uri.https('www.googleapis.com', '/drive/v3/about', {'fields': 'user(emailAddress)'}), headers: _auth(token)));
    if (r.statusCode != 200) _fail(r);
    return '${((jsonDecode(r.body) as Map)['user'] as Map?)?['emailAddress'] ?? ''}';
  }
}
