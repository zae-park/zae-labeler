// lib/src/features/datasource/data/drive_gateway_io.dart
//
// 데스크톱 앱의 Drive 연결: 시스템 브라우저로 Google 로그인([DesktopGoogleOAuth]).
// - 앱을 켜 둔 동안은 갱신 토큰으로 브라우저 없이 다시 연결합니다(기기에 저장하지 않음).
// - 피커(Google Picker)는 웹 전용이라 공유받은 폴더에서 파일 고르기는 지원하지 않습니다.
// - 휴대폰 앱·빌드 값이 없는 데스크톱에서는 [supported]가 false입니다.
import '../../../infra/google/desktop_oauth.dart';
import 'drive_gateway.dart';

class DesktopDriveGateway implements DriveGateway {
  DesktopDriveGateway(this.oauth);
  final DesktopGoogleOAuth oauth;
  String? _refresh;

  @override
  bool get supported => oauth.supported;

  @override
  Future<void> prepare({required String clientId}) async {}

  @override
  Future<String> requestToken({bool consent = false}) async {
    if (!consent && _refresh != null) {
      try {
        return (await oauth.refresh(_refresh!)).accessToken;
      } on DesktopOAuthException {
        _refresh = null; // 권한을 거둬 갔으면 브라우저로 다시
      }
    }
    try {
      final t = await oauth.authorize(scopes: const [driveFileScope]);
      _refresh = t.refreshToken ?? _refresh;
      return t.accessToken;
    } on DesktopOAuthException catch (e) {
      throw DriveException(switch (e.problem) {
        DesktopOAuthProblem.unsupported => DriveProblem.unsupported,
        DesktopOAuthProblem.browserFailed => DriveProblem.popupBlocked,
        DesktopOAuthProblem.timedOut => DriveProblem.popupClosed,
        DesktopOAuthProblem.denied => DriveProblem.consentDenied,
        DesktopOAuthProblem.exchangeFailed => DriveProblem.network,
      }, e.detail);
    }
  }

  @override
  Future<List<DriveFile>?> pick({
    required String token,
    required String apiKey,
    required String appId,
    required List<String> mimeTypes,
    String? locale,
    String? parentId,
  }) async => throw const DriveException(DriveProblem.unsupported);
}

DriveGateway createDriveGateway() => DesktopDriveGateway(createDesktopGoogleOAuth());
