// lib/src/features/data/drive/drive_import.dart
//
// Google Drive에서 고른 파일을 내려받아 기기에 보관할 수 있게 바이트로 돌려줍니다.
// 토큰이 1시간이면 만료되므로 주소로 남기지 않고 고르는 즉시 내려받습니다.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../../firebase_options.dart';
import '../../../core/models/data/file_type.dart';
import 'drive_gateway.dart';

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
  const DriveConfig({required this.clientId, required this.apiKey, required this.appId});

  static const _defaultClientId = '481999041784-j1n0aiuc0isbef0blpihuo4d35oqk8kr.apps.googleusercontent.com';

  factory DriveConfig.fromEnvironment() {
    const env = String.fromEnvironment('GOOGLE_DRIVE_CLIENT_ID');
    return DriveConfig(
      clientId: env.isNotEmpty ? env : _defaultClientId,
      apiKey: DefaultFirebaseOptions.web.apiKey,
      appId: DefaultFirebaseOptions.web.messagingSenderId,
    );
  }

  bool get ready => clientId.isNotEmpty && apiKey.isNotEmpty && appId.isNotEmpty;

  /// 운영자가 켜야 하는 콘솔 화면
  Uri get driveApiUrl => Uri.parse('https://console.cloud.google.com/apis/library/drive.googleapis.com?project=${DefaultFirebaseOptions.web.projectId}');
  Uri get pickerApiUrl => Uri.parse('https://console.cloud.google.com/apis/library/picker.googleapis.com?project=${DefaultFirebaseOptions.web.projectId}');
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

  /// 실패가 있었다면 대표 원인
  final DriveProblem? problem;
  const DriveDownloadResult({this.files = const [], this.skipped = 0, this.failed = 0, this.problem});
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
  if (status == 403) {
    if (reason == 'accessNotConfigured' || reason == 'SERVICE_DISABLED' || body.contains('has not been used in project')) return DriveProblem.apiDisabled;
    return DriveProblem.noPermission;
  }
  if (status == 404) return DriveProblem.notFound;
  return DriveProblem.network;
}

class DriveImporter {
  final http.Client client;
  DriveImporter({http.Client? client}) : client = client ?? http.Client();

  /// 고른 파일을 차례로 내려받습니다. [onProgress]에 (끝난 수, 전체)를 알려 줍니다.
  /// 권한·API 문제처럼 모든 파일에 똑같이 실패할 원인이면 바로 멈춥니다.
  Future<DriveDownloadResult> downloadAll(String token, List<DriveFile> picked, {void Function(int done, int total)? onProgress}) async {
    final targets = picked.where((f) => driveFileUsable(f) && (f.size == 0 || f.size <= driveMaxFileBytes)).toList();
    final skipped = picked.length - targets.length;
    final out = <DriveDownloaded>[];
    var failed = 0;
    DriveProblem? problem;
    onProgress?.call(0, targets.length);
    for (final (i, f) in targets.indexed) {
      try {
        final resp = await client
            .get(
              Uri.https('www.googleapis.com', '/drive/v3/files/${f.id}', {'alt': 'media', 'supportsAllDrives': 'true'}),
              headers: {'Authorization': 'Bearer $token'},
            )
            .timeout(const Duration(minutes: 2));
        if (resp.statusCode == 200) {
          out.add(DriveDownloaded(f.name, resp.bodyBytes, f.mimeType.isEmpty ? null : f.mimeType));
        } else {
          failed++;
          problem = driveProblemOf(resp.statusCode, utf8.decode(resp.bodyBytes, allowMalformed: true));
          if (problem == DriveProblem.apiDisabled || problem == DriveProblem.noPermission) {
            failed += targets.length - i - 1;
            onProgress?.call(targets.length, targets.length);
            break;
          }
        }
      } catch (_) {
        failed++;
        problem ??= DriveProblem.network;
      }
      onProgress?.call(i + 1, targets.length);
    }
    return DriveDownloadResult(files: out, skipped: skipped, failed: failed, problem: problem);
  }
}

final driveConfigProvider = Provider<DriveConfig>((ref) => DriveConfig.fromEnvironment());
final driveGatewayProvider = Provider<DriveGateway>((ref) => createDriveGateway());
final driveImporterProvider = Provider<DriveImporter>((ref) => DriveImporter());
