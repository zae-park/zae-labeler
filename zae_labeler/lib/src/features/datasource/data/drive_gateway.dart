// lib/src/features/datasource/data/drive_gateway.dart
//
// Google Drive 연결. 웹: Google Identity Services로 `drive.file` 권한 토큰을 받고,
// Google Picker로 사용자가 고른 파일만 엽니다. 데스크톱 앱: 시스템 브라우저로 로그인(drive_gateway_io.dart, 피커 없음).
// 휴대폰 앱은 지원하지 않습니다.
import 'drive_gateway_stub.dart' if (dart.library.io) 'drive_gateway_io.dart' if (dart.library.js_interop) 'drive_gateway_web.dart' as impl;

/// 사용자가 고른 파일만 읽는 권한(민감 권한이 아니어서 Google 앱 심사가 필요 없음)
const driveFileScope = 'https://www.googleapis.com/auth/drive.file';

/// 피커에서 고른 파일
class DriveFile {
  final String id;
  final String name;
  final String mimeType;

  /// 피커가 알려 준 크기(모르면 0)
  final int size;
  const DriveFile({required this.id, required this.name, this.mimeType = '', this.size = 0});
}

/// 드라이브 연결이 막힌 원인
enum DriveProblem {
  /// 운영자 설정(OAuth 클라이언트 ID)이 없음
  notConfigured,

  /// 이 플랫폼에서는 지원하지 않음(웹 전용)
  unsupported,

  /// Google 스크립트를 불러오지 못함(네트워크·광고 차단기)
  scriptFailed,

  /// 팝업이 막힘
  popupBlocked,

  /// 사용자가 로그인 창을 닫음
  popupClosed,

  /// 권한을 허락하지 않음(체크를 풀었거나 거부)
  consentDenied,

  /// 파일을 고르지 않고 닫음
  cancelled,

  /// 프로젝트에서 Drive API가 꺼져 있음(운영자)
  apiDisabled,

  /// 토큰에 권한이 없음/만료
  noPermission,

  /// 파일을 찾을 수 없음
  notFound,

  /// Google 요청 한도에 걸림(잠시 뒤 다시)
  rateLimited,

  /// Drive 저장 공간이 가득 참
  quotaExceeded,

  /// 그 밖의 네트워크·서버 오류
  network,
}

class DriveException implements Exception {
  final DriveProblem problem;
  final String? detail;
  const DriveException(this.problem, [this.detail]);
  @override
  String toString() => 'DriveException(${problem.name}${detail == null ? '' : ': $detail'})';
}

/// 브라우저의 Google 스크립트와 이야기하는 부분. 테스트에서는 가짜로 바꿉니다.
abstract class DriveGateway {
  bool get supported;

  /// 스크립트를 미리 불러오고 토큰 클라이언트를 만듭니다. 버튼을 누르기 전에 불러 둬야 팝업이 막히지 않습니다.
  Future<void> prepare({required String clientId});

  /// 권한 토큰을 받습니다(팝업). [consent]가 true면 권한 화면을 다시 보여 줍니다.
  Future<String> requestToken({bool consent = false});

  /// 피커를 띄웁니다. 닫으면 null. [parentId]를 주면 그 폴더 안을 보여 줍니다(공유받은 폴더의 파일 고르기).
  Future<List<DriveFile>?> pick({
    required String token,
    required String apiKey,
    required String appId,
    required List<String> mimeTypes,
    String? locale,
    String? parentId,
  });
}

DriveGateway createDriveGateway() => impl.createDriveGateway();
