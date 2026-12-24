// lib/src/features/datasource/application/drive_import.dart
//
// Google Drive에서 고른 파일을 내려받아 기기에 보관할 수 있게 바이트로 돌려줍니다.
// 토큰이 1시간이면 만료되므로 주소로 남기지 않고 고르는 즉시 내려받습니다.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/models/data/file_type.dart';
import '../data/drive_gateway.dart';

/// 운영자가 정하는 값.
/// - clientId: Google Cloud 콘솔 → API 및 서비스 → 사용자 인증 정보 → OAuth 2.0 클라이언트 ID(웹).
///   Firebase 콘솔 → Authentication → 로그인 방법 → Google → 웹 SDK 구성의 "웹 클라이언트 ID"와 같습니다.
///   비밀 값이 아니어서 코드에 둬도 됩니다. `--dart-define=GOOGLE_DRIVE_CLIENT_ID=...`로 바꿀 수 있습니다.
/// - apiKey: 브라우저용 API 키(Firebase 웹 키). Google Picker API가 허용돼 있어야 합니다.
/// - appId: Google Cloud 프로젝트 번호.
class DriveConfig {
  final String clientId;
  final String apiKey;
  final String appId;

  /// Google Cloud 프로젝트 ID(콘솔 링크용)
  final String projectId;
  const DriveConfig({required this.clientId, required this.apiKey, required this.appId, this.projectId = ''});

  static const _defaultClientId = '481999041784-j1n0aiuc0isbef0blpihuo4d35oqk8kr.apps.googleusercontent.com';

  /// 클라이언트 ID는 빌드 값(GOOGLE_DRIVE_CLIENT_ID)이나 기본값, 키·프로젝트 번호는 Firebase 웹 설정에서.
  /// 앱 시작 때(app/bootstrap.dart) Firebase 설정을 넣어 만듭니다.
  factory DriveConfig.fromEnvironment({required String apiKey, required String messagingSenderId, required String projectId}) {
    const env = String.fromEnvironment('GOOGLE_DRIVE_CLIENT_ID');
    return DriveConfig(clientId: env.isNotEmpty ? env : _defaultClientId, apiKey: apiKey, appId: messagingSenderId, projectId: projectId);
  }

  /// 설정이 없음(앱 시작 때 넣지 않은 경우·테스트): 드라이브 가져오기를 숨깁니다.
  static const none = DriveConfig(clientId: '', apiKey: '', appId: '');

  bool get ready => clientId.isNotEmpty && apiKey.isNotEmpty && appId.isNotEmpty;

  /// 운영자가 켜야 하는 콘솔 화면
  Uri get driveApiUrl => Uri.parse('https://console.cloud.google.com/apis/library/drive.googleapis.com?project=$projectId');
  Uri get pickerApiUrl => Uri.parse('https://console.cloud.google.com/apis/library/picker.googleapis.com?project=$projectId');
}

/// 피커에 보여 줄 파일 종류(앱이 읽을 수 있는 것만)
const driveMimeTypes = [
  'image/png',
  'image/jpeg',
  'image/gif',
  'image/webp',
  'image/bmp',
  'text/csv',
  'text/plain',
  'text/markdown',
  'text/x-markdown',
  'application/json',
  'application/x-ndjson',
];

/// 파일 하나 크기 한도(브라우저 저장소에 보관하므로)
const driveMaxFileBytes = 100 * 1024 * 1024;

/// 한 번에 가져올 전체 크기 한도(브라우저 메모리가 넘치지 않도록)
const driveMaxTotalBytes = 500 * 1024 * 1024;

/// 동시에 내려받을 파일 수
const driveParallel = 4;

class DriveDownloaded {
  final String name;
  final Uint8List bytes;
  final String? mimeType;
  const DriveDownloaded(this.name, this.bytes, this.mimeType);
}

class DriveDownloadResult {
  final List<DriveDownloaded> files;

  /// 형식을 지원하지 않거나 너무 커서 건너뛴 수
  final int skipped;

  /// 내려받지 못한 수
  final int failed;

  /// 전체 크기 한도를 넘어 건너뛴 수
  final int overBudget;

  /// 실패가 있었다면 대표 원인
  final DriveProblem? problem;

  /// 중간에 멈춤(창을 닫음)
  final bool cancelled;
  const DriveDownloadResult({this.files = const [], this.skipped = 0, this.failed = 0, this.overBudget = 0, this.problem, this.cancelled = false});
}

/// 앱이 읽을 수 있는 파일인지
bool driveFileUsable(DriveFile f) => FileTypeX.fromFilename(f.name) != FileType.unsupported || f.mimeType.startsWith('image/') && f.mimeType != 'image/svg+xml';

/// Drive API 오류 응답 → 원인
DriveProblem driveProblemOf(int status, String body) {
  var reason = '';
  try {
    final j = jsonDecode(body);
    final err = j is Map ? j['error'] : null;
    final errs = err is Map ? err['errors'] : null;
    if (errs is List && errs.isNotEmpty) reason = '${(errs.first as Map)['reason'] ?? ''}';
    if (reason.isEmpty && err is Map) reason = '${err['status'] ?? ''}';
  } catch (_) {}
  if (status == 401) return DriveProblem.noPermission;
  if (status == 429 || reason == 'rateLimitExceeded' || reason == 'userRateLimitExceeded' || reason == 'RESOURCE_EXHAUSTED') return DriveProblem.rateLimited;
  if (status == 403) {
    if (reason == 'accessNotConfigured' || reason == 'SERVICE_DISABLED' || body.contains('has not been used in project')) return DriveProblem.apiDisabled;
    return DriveProblem.noPermission;
  }
  if (status == 404) return DriveProblem.notFound;
  return DriveProblem.network;
}

class DriveImporter {
  final http.Client client;

  /// 다시 시도 전 기다리기(테스트에서 바꿈)
  final Future<void> Function(Duration) sleep;
  DriveImporter({http.Client? client, Future<void> Function(Duration)? sleep}) : client = client ?? http.Client(), sleep = sleep ?? Future.delayed;

  static const _retryDelays = [Duration(seconds: 1), Duration(seconds: 3), Duration(seconds: 8)];

  /// 고른 파일을 [driveParallel]개씩 동시에 내려받습니다. 결과 순서는 고른 순서를 따릅니다.
  /// - 요청 한도(429)·서버 오류(5xx)는 잠깐 기다렸다가 다시 시도합니다.
  /// - 권한·API 문제처럼 모든 파일에 똑같이 실패할 원인이면 나머지는 시도하지 않습니다.
  /// - 전체 크기가 [driveMaxTotalBytes]를 넘으면 그 뒤 파일은 건너뜁니다.
  /// - [cancelled]가 true를 돌려주면(창을 닫음) 새 파일을 시작하지 않습니다.
  /// [onProgress]에 (끝난 수, 전체)를 알려 줍니다.
  Future<DriveDownloadResult> downloadAll(
    String token,
    List<DriveFile> picked, {
    void Function(int done, int total)? onProgress,
    bool Function()? cancelled,
  }) async {
    final usable = picked.where((f) => driveFileUsable(f) && (f.size == 0 || f.size <= driveMaxFileBytes)).toList();
    final skipped = picked.length - usable.length;
    // 크기를 아는 파일은 미리 한도 안에서 고릅니다(모르는 파일은 받은 뒤 확인).
    var planned = 0, overBudget = 0;
    final targets = <DriveFile>[];
    for (final f in usable) {
      if (f.size > 0 && planned + f.size > driveMaxTotalBytes) {
        overBudget++;
        continue;
      }
      planned += f.size;
      targets.add(f);
    }

    final got = List<DriveDownloaded?>.filled(targets.length, null);
    var next = 0, done = 0, failed = 0, received = 0;
    DriveProblem? problem;
    var fatal = false, stopped = false;
    onProgress?.call(0, targets.length);

    Future<void> worker() async {
      while (true) {
        if (fatal) return;
        if (cancelled?.call() ?? false) {
          stopped = true;
          return;
        }
        if (next >= targets.length) return;
        final i = next++;
        final f = targets[i];
        final (file, err) = await _download(token, f);
        if (file != null) {
          if (received + file.bytes.length > driveMaxTotalBytes) {
            overBudget++;
          } else {
            received += file.bytes.length;
            got[i] = file;
          }
        } else {
          failed++;
          problem = err;
          if (err == DriveProblem.apiDisabled || err == DriveProblem.noPermission) fatal = true;
        }
        done++;
        onProgress?.call(done, targets.length);
      }
    }

    await Future.wait([for (var w = 0; w < driveParallel; w++) worker()]);
    if (fatal) failed += targets.length - done;
    return DriveDownloadResult(
      files: [for (final f in got) ?f],
      skipped: skipped,
      failed: failed,
      overBudget: overBudget,
      problem: problem,
      cancelled: stopped && !fatal,
    );
  }

  Future<(DriveDownloaded?, DriveProblem?)> _download(String token, DriveFile f) async {
    for (var attempt = 0; ; attempt++) {
      DriveProblem p;
      try {
        final resp = await client
            .get(
              Uri.https('www.googleapis.com', '/drive/v3/files/${f.id}', {'alt': 'media', 'supportsAllDrives': 'true'}),
              headers: {'Authorization': 'Bearer $token'},
            )
            .timeout(const Duration(minutes: 2));
        if (resp.statusCode == 200) return (DriveDownloaded(f.name, resp.bodyBytes, f.mimeType.isEmpty ? null : f.mimeType), null);
        p = driveProblemOf(resp.statusCode, utf8.decode(resp.bodyBytes, allowMalformed: true));
        final retry = p == DriveProblem.rateLimited || resp.statusCode >= 500;
        if (!retry || attempt >= _retryDelays.length) return (null, p);
      } catch (_) {
        p = DriveProblem.network;
        if (attempt >= 1) return (null, p); // 연결 오류는 한 번만 다시
      }
      await sleep(_retryDelays[attempt]);
    }
  }
}

/// 앱 시작 때 Firebase 설정으로 override 합니다(app/bootstrap.dart).
final driveConfigProvider = Provider<DriveConfig>((ref) => DriveConfig.none);
final driveGatewayProvider = Provider<DriveGateway>((ref) => createDriveGateway());
final driveImporterProvider = Provider<DriveImporter>((ref) => DriveImporter());
