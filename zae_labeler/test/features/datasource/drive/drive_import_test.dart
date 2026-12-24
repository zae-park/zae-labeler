import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/firebase_options.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zae_labeler/src/features/datasource/data/drive_gateway.dart';
import 'package:zae_labeler/src/features/datasource/application/drive_import.dart';

void main() {
  test('Drive API 오류 → 원인', () {
    expect(driveProblemOf(403, '{"error":{"errors":[{"reason":"accessNotConfigured"}]}}'), DriveProblem.apiDisabled);
    expect(
      driveProblemOf(403, '{"error":{"status":"PERMISSION_DENIED","message":"Google Drive API has not been used in project 1"}}'),
      DriveProblem.apiDisabled,
    );
    expect(driveProblemOf(403, '{"error":{"errors":[{"reason":"insufficientPermissions"}]}}'), DriveProblem.noPermission);
    expect(driveProblemOf(401, ''), DriveProblem.noPermission);
    expect(driveProblemOf(404, ''), DriveProblem.notFound);
    expect(driveProblemOf(500, 'x'), DriveProblem.network);
    expect(driveProblemOf(429, ''), DriveProblem.rateLimited);
    expect(driveProblemOf(403, '{"error":{"errors":[{"reason":"userRateLimitExceeded"}]}}'), DriveProblem.rateLimited);
  });

  test('설정: 기본 클라이언트 ID로 준비됨, 키·프로젝트 번호는 Firebase 설정에서', () {
    final c = DriveConfig.fromEnvironment(
      apiKey: DefaultFirebaseOptions.web.apiKey,
      messagingSenderId: DefaultFirebaseOptions.web.messagingSenderId,
      projectId: DefaultFirebaseOptions.web.projectId,
    );
    expect(c.clientId, endsWith('.apps.googleusercontent.com'));
    expect(c.clientId, startsWith('481999041784-'));
    expect(c.ready, isTrue);
    expect(c.apiKey, isNotEmpty);
    expect(c.appId, '481999041784');
    expect(const DriveConfig(clientId: '', apiKey: 'k', appId: '1').ready, isFalse);
    expect(const DriveConfig(clientId: 'c', apiKey: 'k', appId: '1').ready, isTrue);
    expect(DriveConfig.none.ready, isFalse);
    expect(c.driveApiUrl.query, 'project=${DefaultFirebaseOptions.web.projectId}');
  });

  test('내려받기: 토큰을 붙이고, 지원하지 않는·너무 큰 파일은 건너뜀', () async {
    final seen = <String>[];
    final client = MockClient((req) async {
      seen.add('${req.url.path} ${req.headers['Authorization']}');
      return http.Response.bytes(Uint8List.fromList([1, 2, 3]), 200);
    });
    final progress = <(int, int)>[];
    final r = await DriveImporter(client: client).downloadAll('T', const [
      DriveFile(id: 'a', name: 'cat.png', mimeType: 'image/png', size: 10),
      DriveFile(id: 'b', name: 'photo', mimeType: 'image/jpeg'),
      DriveFile(id: 'c', name: 'doc.pdf', mimeType: 'application/pdf'),
      DriveFile(id: 'd', name: 'huge.png', mimeType: 'image/png', size: driveMaxFileBytes + 1),
      DriveFile(id: 'e', name: 'x.svg', mimeType: 'image/svg+xml'),
    ], onProgress: (d, t) => progress.add((d, t)));
    expect(r.files.map((f) => f.name), ['cat.png', 'photo']);
    expect((r.skipped, r.failed, r.problem), (3, 0, null));
    expect(seen, ['/drive/v3/files/a Bearer T', '/drive/v3/files/b Bearer T']);
    expect(progress.last, (2, 2));
  });

  test('API가 꺼져 있으면 나머지는 시도하지 않음', () async {
    var calls = 0;
    final client = MockClient((_) async {
      calls++;
      return http.Response('{"error":{"errors":[{"reason":"accessNotConfigured"}]}}', 403);
    });
    final r = await DriveImporter(client: client).downloadAll('T', [for (var i = 0; i < 10; i++) DriveFile(id: '$i', name: '$i.png')]);
    expect(calls, lessThanOrEqualTo(driveParallel), reason: '이미 시작한 것만');
    expect((r.files.length, r.failed, r.problem, r.cancelled), (0, 10, DriveProblem.apiDisabled, false));
  });

  test('일부만 실패하면 받은 것은 남김', () async {
    final client = MockClient((req) async => req.url.path.endsWith('/b') ? http.Response('', 404) : http.Response('ok', 200));
    final r = await DriveImporter(client: client).downloadAll('T', const [DriveFile(id: 'a', name: 'a.txt'), DriveFile(id: 'b', name: 'b.txt')]);
    expect((r.files.length, r.failed, r.problem), (1, 1, DriveProblem.notFound));
  });

  test('동시에 내려받아도 결과는 고른 순서', () async {
    var running = 0, peak = 0;
    final client = MockClient((req) async {
      running++;
      peak = running > peak ? running : peak;
      final id = int.parse(req.url.pathSegments.last);
      await Future<void>.delayed(Duration(milliseconds: 20 - id));
      running--;
      return http.Response('$id', 200);
    });
    final r = await DriveImporter(client: client).downloadAll('T', [for (var i = 0; i < 10; i++) DriveFile(id: '$i', name: '$i.txt')]);
    expect(r.files.map((f) => f.name), [for (var i = 0; i < 10; i++) '$i.txt']);
    expect(peak, driveParallel);
  });

  test('요청 한도·서버 오류는 기다렸다 다시 시도', () async {
    final tries = <String, int>{};
    final waits = <Duration>[];
    final client = MockClient((req) async {
      final id = req.url.pathSegments.last;
      final n = tries[id] = (tries[id] ?? 0) + 1;
      if (id == 'a' && n <= 2) return http.Response('', 429);
      if (id == 'b' && n == 1) return http.Response('', 503);
      if (id == 'c') return http.Response('', 429);
      return http.Response('ok', 200);
    });
    final r = await DriveImporter(
      client: client,
      sleep: (d) async => waits.add(d),
    ).downloadAll('T', const [DriveFile(id: 'a', name: 'a.txt'), DriveFile(id: 'b', name: 'b.txt'), DriveFile(id: 'c', name: 'c.txt')]);
    expect(r.files.map((f) => f.name), ['a.txt', 'b.txt']);
    expect((tries['a'], tries['b'], tries['c']), (3, 2, 4));
    expect((r.failed, r.problem), (1, DriveProblem.rateLimited));
    expect(waits, isNotEmpty);
  });

  test('한 번에 가져오는 전체 크기 한도를 넘는 파일은 건너뜀', () async {
    const big = 90 * 1024 * 1024; // 6개면 540MB > 500MB
    final client = MockClient((_) async => http.Response('ok', 200));
    final r = await DriveImporter(client: client)
        .downloadAll('T', [for (var i = 0; i < 6; i++) DriveFile(id: '$i', name: '$i.png', size: big), const DriveFile(id: 'c', name: 'c.png', size: 10)]);
    expect(r.files.map((f) => f.name), ['0.png', '1.png', '2.png', '3.png', '4.png', 'c.png']);
    expect((r.overBudget, r.skipped, r.failed), (1, 0, 0));
  });

  test('창을 닫으면 새 파일은 시작하지 않음', () async {
    var calls = 0;
    var closed = false;
    final client = MockClient((_) async {
      calls++;
      closed = true;
      return http.Response('ok', 200);
    });
    final r = await DriveImporter(client: client).downloadAll('T', [for (var i = 0; i < 20; i++) DriveFile(id: '$i', name: '$i.txt')], cancelled: () => closed);
    expect(calls, lessThanOrEqualTo(driveParallel));
    expect(r.cancelled, isTrue);
  });
}
