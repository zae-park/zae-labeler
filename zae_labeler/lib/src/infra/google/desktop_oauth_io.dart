// lib/src/infra/google/desktop_oauth_io.dart
//
// 루프백 OAuth(RFC 8252) + PKCE(RFC 7636). 휴대폰(Android·iOS)은 지원하지 않습니다.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart' show sha256;
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'desktop_oauth.dart';

class LoopbackGoogleOAuth implements DesktopGoogleOAuth {
  LoopbackGoogleOAuth({
    this.clientId = desktopGoogleClientId,
    this.clientSecret = desktopGoogleClientSecret,
    http.Client? client,
    Future<bool> Function(Uri url)? openBrowser,
    bool? desktop,
    this.timeout = const Duration(minutes: 3),
  }) : _client = client ?? http.Client(),
       _open = openBrowser ?? ((u) => launchUrl(u, mode: LaunchMode.externalApplication)),
       _desktop = desktop ?? (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

  final String clientId;
  final String clientSecret;
  final Duration timeout;
  final http.Client _client;
  final Future<bool> Function(Uri url) _open;
  final bool _desktop;

  static final _token = Uri.https('oauth2.googleapis.com', '/token');

  @override
  bool get supported => _desktop && clientId.isNotEmpty;

  static String _random(int bytes) {
    final r = Random.secure();
    return base64UrlEncode(List<int>.generate(bytes, (_) => r.nextInt(256))).replaceAll('=', '');
  }

  @override
  Future<GoogleTokens> authorize({required List<String> scopes, String? loginHint, Future<void>? cancel}) async {
    if (!supported) throw const DesktopOAuthException(DesktopOAuthProblem.unsupported);
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    try {
      final redirect = 'http://127.0.0.1:${server.port}';
      final verifier = _random(48);
      final challenge = base64UrlEncode(sha256.convert(ascii.encode(verifier)).bytes).replaceAll('=', '');
      final state = _random(16);
      final url = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
        'client_id': clientId,
        'redirect_uri': redirect,
        'response_type': 'code',
        'scope': scopes.join(' '),
        'code_challenge': challenge,
        'code_challenge_method': 'S256',
        'state': state,
        'login_hint': ?loginHint,
      });

      final got = Completer<Map<String, String>>();
      final sub = server.listen((req) async {
        final q = req.uri.queryParameters;
        // 파비콘 같은 다른 요청은 무시합니다. state가 다르면 다른 곳에서 온 요청입니다.
        if (q['state'] != state) {
          req.response.statusCode = HttpStatus.notFound;
          await req.response.close();
          return;
        }
        final ok = q['code'] != null;
        req.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.html;
        req.response.write(_page(ok));
        await req.response.close();
        if (!got.isCompleted) got.complete(q);
      });
      try {
        if (!await _open(url)) throw const DesktopOAuthException(DesktopOAuthProblem.browserFailed);
        final wait = <Future<Map<String, String>?>>[got.future, Future<Map<String, String>?>.delayed(timeout, () => null), ?cancel?.then((_) => null)];
        final q = await Future.any(wait);
        if (q == null) throw const DesktopOAuthException(DesktopOAuthProblem.timedOut);
        if (q['code'] case final code?) {
          return await _exchange({'code': code, 'code_verifier': verifier, 'redirect_uri': redirect, 'grant_type': 'authorization_code'});
        }
        throw DesktopOAuthException(DesktopOAuthProblem.denied, q['error']);
      } finally {
        await sub.cancel();
      }
    } finally {
      await server.close(force: true);
    }
  }

  @override
  Future<GoogleTokens> refresh(String refreshToken) => _exchange({'refresh_token': refreshToken, 'grant_type': 'refresh_token'}, keepRefresh: refreshToken);

  Future<GoogleTokens> _exchange(Map<String, String> body, {String? keepRefresh}) async {
    final http.Response r;
    try {
      r = await _client.post(_token, body: {...body, 'client_id': clientId, if (clientSecret.isNotEmpty) 'client_secret': clientSecret});
    } catch (e) {
      throw DesktopOAuthException(DesktopOAuthProblem.exchangeFailed, '$e');
    }
    if (r.statusCode != 200) throw DesktopOAuthException(DesktopOAuthProblem.exchangeFailed, '${r.statusCode}');
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    final access = j['access_token'] as String?;
    if (access == null) throw const DesktopOAuthException(DesktopOAuthProblem.exchangeFailed, 'no access_token');
    return GoogleTokens(
      accessToken: access,
      idToken: j['id_token'] as String?,
      refreshToken: j['refresh_token'] as String? ?? keepRefresh,
      expiresAt: DateTime.now().add(Duration(seconds: (j['expires_in'] as num?)?.toInt() ?? 3600)),
    );
  }

  static String _page(bool ok) =>
      '<!doctype html><meta charset="utf-8"><title>ZAE Labeler</title>'
      '<body style="font-family:system-ui,sans-serif;text-align:center;padding:48px">'
      '<h2>${ok ? '✓' : '✕'} ZAE Labeler</h2>'
      '<p>${ok ? '연결했습니다. 이 창을 닫고 앱으로 돌아가세요.<br>Connected. You can close this tab.' : '연결하지 않았습니다. 앱으로 돌아가세요.<br>Not connected. Return to the app.'}</p>'
      '</body>';
}

DesktopGoogleOAuth createDesktopGoogleOAuth() => LoopbackGoogleOAuth();
