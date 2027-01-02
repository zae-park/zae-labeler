// test/infra/desktop_oauth_test.dart
//
// 데스크톱 Google 로그인(루프백 + PKCE): 브라우저가 돌아온 코드를 토큰으로 바꾸고,
// 거부·시간 초과·다른 요청을 가려내며, Drive 연결은 앱을 켜 둔 동안 갱신 토큰으로 브라우저 없이 다시 연결한다.
@TestOn('vm') // 데스크톱 앱 전용(브라우저는 웹 로그인 경로)
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' show sha256;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:zae_labeler/src/features/datasource/data/drive_gateway.dart';
import 'package:zae_labeler/src/features/datasource/data/drive_gateway_io.dart' show DesktopDriveGateway;
import 'package:zae_labeler/src/infra/google/desktop_oauth.dart';
import 'package:zae_labeler/src/infra/google/desktop_oauth_io.dart' show LoopbackGoogleOAuth;

/// 브라우저 대신: Google 로그인 주소를 받아 돌아올 주소로 [query]를 붙여 요청합니다.
Future<bool> Function(Uri) _browser(List<Uri> opened, Map<String, String> Function(Uri auth) query, {bool strayFirst = false}) => (auth) async {
  opened.add(auth);
  final back = Uri.parse(auth.queryParameters['redirect_uri']!);
  // 테스트 바인딩이 HttpClient를 막아 두므로 소켓으로 직접 요청합니다(브라우저 역할).
  Future<String> hit(Map<String, String> q) async {
    final sock = await Socket.connect(InternetAddress.loopbackIPv4, back.port);
    sock.write(
      'GET ${back.replace(queryParameters: q).path.isEmpty ? '/' : back.path}?${Uri(queryParameters: q).query} HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n',
    );
    await sock.flush();
    final out = await utf8.decoder.bind(sock).join();
    sock.destroy();
    return out;
  }

  Future(() async {
    if (strayFirst) await hit({'code': 'evil', 'state': 'wrong'});
    await hit(query(auth));
  });
  return true;
};

void main() {
  late List<http.Request> posts;
  MockClient tokenServer({int status = 200}) => MockClient((r) async {
    posts.add(r);
    final b = Uri.splitQueryString(r.body);
    if (status != 200) return http.Response('{"error":"invalid_grant"}', status);
    return http.Response(
      jsonEncode({
        'access_token': 'at-${b['grant_type']}',
        'expires_in': 3599,
        if (b['grant_type'] == 'authorization_code') ...{'refresh_token': 'rt', 'id_token': 'idt'},
      }),
      200,
    );
  });
  setUp(() => posts = []);

  test('빌드 값(클라이언트 ID)이 없거나 휴대폰이면 쓰지 않는다', () {
    expect(LoopbackGoogleOAuth(clientId: '', desktop: true).supported, isFalse);
    expect(LoopbackGoogleOAuth(clientId: 'cid', desktop: false).supported, isFalse);
    expect(LoopbackGoogleOAuth(clientId: 'cid', desktop: true).supported, isTrue);
    expect(createDesktopGoogleOAuth().supported, isFalse, reason: '테스트 빌드에는 GOOGLE_DESKTOP_CLIENT_ID가 없음');
  });

  test('브라우저가 돌아온 코드를 PKCE와 함께 토큰으로 바꾼다(다른 요청은 무시)', () async {
    final opened = <Uri>[];
    final oauth = LoopbackGoogleOAuth(
      clientId: 'cid',
      clientSecret: 'sec',
      desktop: true,
      client: tokenServer(),
      openBrowser: _browser(opened, (a) => {'code': 'c1', 'state': a.queryParameters['state']!}, strayFirst: true),
    );
    final t = await oauth.authorize(scopes: const ['openid', 'email'], loginHint: 'a@b.c');
    expect(t.accessToken, 'at-authorization_code');
    expect(t.idToken, 'idt');
    expect(t.refreshToken, 'rt');

    final a = opened.single.queryParameters;
    expect(opened.single.host, 'accounts.google.com');
    expect(a['scope'], 'openid email');
    expect(a['login_hint'], 'a@b.c');
    expect(a['code_challenge_method'], 'S256');
    expect(a['redirect_uri'], startsWith('http://127.0.0.1:'));

    final body = Uri.splitQueryString(posts.single.body);
    expect(body['code'], 'c1', reason: 'state가 다른 요청(evil)은 쓰지 않음');
    expect(body['client_secret'], 'sec');
    expect(body['redirect_uri'], a['redirect_uri']);
    final challenge = base64UrlEncode(sha256.convert(ascii.encode(body['code_verifier']!)).bytes).replaceAll('=', '');
    expect(challenge, a['code_challenge']);
  });

  test('거부하면 denied, 돌아오지 않으면 timedOut, 토큰 교환이 실패하면 exchangeFailed', () async {
    final denied = LoopbackGoogleOAuth(
      clientId: 'cid',
      desktop: true,
      client: tokenServer(),
      openBrowser: _browser([], (a) => {'error': 'access_denied', 'state': a.queryParameters['state']!}),
    );
    await expectLater(
      denied.authorize(scopes: const ['email']),
      throwsA(isA<DesktopOAuthException>().having((e) => e.problem, 'problem', DesktopOAuthProblem.denied)),
    );

    final silent = LoopbackGoogleOAuth(
      clientId: 'cid',
      desktop: true,
      client: tokenServer(),
      openBrowser: (_) async => true,
      timeout: const Duration(milliseconds: 200),
    );
    await expectLater(
      silent.authorize(scopes: const ['email']),
      throwsA(isA<DesktopOAuthException>().having((e) => e.problem, 'problem', DesktopOAuthProblem.timedOut)),
    );

    final noBrowser = LoopbackGoogleOAuth(clientId: 'cid', desktop: true, client: tokenServer(), openBrowser: (_) async => false);
    await expectLater(
      noBrowser.authorize(scopes: const ['email']),
      throwsA(isA<DesktopOAuthException>().having((e) => e.problem, 'problem', DesktopOAuthProblem.browserFailed)),
    );

    final bad = LoopbackGoogleOAuth(
      clientId: 'cid',
      desktop: true,
      client: tokenServer(status: 400),
      openBrowser: _browser([], (a) => {'code': 'c', 'state': a.queryParameters['state']!}),
    );
    await expectLater(
      bad.authorize(scopes: const ['email']),
      throwsA(isA<DesktopOAuthException>().having((e) => e.problem, 'problem', DesktopOAuthProblem.exchangeFailed)),
    );
  });

  test('Drive 연결: 처음엔 브라우저, 다음부터는 갱신 토큰으로(권한을 거둬 가면 다시 브라우저)', () async {
    final opened = <Uri>[];
    var refreshFails = false;
    final server = MockClient((r) async {
      posts.add(r);
      final b = Uri.splitQueryString(r.body);
      if (b['grant_type'] == 'refresh_token' && refreshFails) return http.Response('{}', 400);
      return http.Response(jsonEncode({'access_token': 'at-${b['grant_type']}', 'expires_in': 3599, if (b['code'] != null) 'refresh_token': 'rt'}), 200);
    });
    final gw = DesktopDriveGateway(
      LoopbackGoogleOAuth(
        clientId: 'cid',
        desktop: true,
        client: server,
        openBrowser: _browser(opened, (a) => {'code': 'c', 'state': a.queryParameters['state']!}),
      ),
    );
    expect(gw.supported, isTrue);
    expect(await gw.requestToken(), 'at-authorization_code');
    expect(opened.single.queryParameters['scope'], driveFileScope);
    expect(await gw.requestToken(), 'at-refresh_token');
    expect(opened, hasLength(1));
    refreshFails = true;
    expect(await gw.requestToken(), 'at-authorization_code');
    expect(opened, hasLength(2));
    await expectLater(
      gw.pick(token: 't', apiKey: '', appId: '', mimeTypes: const []),
      throwsA(isA<DriveException>().having((e) => e.problem, 'problem', DriveProblem.unsupported)),
    );
  });

  test('Drive 연결 실패 원인을 Drive 문제로 바꾼다', () async {
    final gw = DesktopDriveGateway(
      LoopbackGoogleOAuth(clientId: 'cid', desktop: true, openBrowser: (_) async => true, timeout: const Duration(milliseconds: 100)),
    );
    await expectLater(gw.requestToken(), throwsA(isA<DriveException>().having((e) => e.problem, 'problem', DriveProblem.popupClosed)));
  });
}
