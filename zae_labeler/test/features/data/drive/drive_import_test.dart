import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zae_labeler/src/features/data/drive/drive_gateway.dart';
import 'package:zae_labeler/src/features/data/drive/drive_import.dart';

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
  });

  test('설정: 기본 클라이언트 ID로 준비됨, 키·프로젝트 번호는 Firebase 설정에서', () {
    final c = DriveConfig.fromEnvironment();
    expect(c.clientId, endsWith('.apps.googleusercontent.com'));
    expect(c.clientId, startsWith('481999041784-'));
    expect(c.ready, isTrue);
    expect(c.apiKey, isNotEmpty);
    expect(c.appId, '481999041784');
    expect(const DriveConfig(clientId: '', apiKey: 'k', appId: '1').ready, isFalse);
    expect(const DriveConfig(clientId: 'c', apiKey: 'k', appId: '1').ready, isTrue);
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
    final r = await DriveImporter(client: client)
        .downloadAll('T', const [DriveFile(id: 'a', name: 'a.png'), DriveFile(id: 'b', name: 'b.png'), DriveFile(id: 'c', name: 'c.png')]);
    expect(calls, 1);
    expect((r.files.length, r.failed, r.problem), (0, 3, DriveProblem.apiDisabled));
  });

  test('일부만 실패하면 받은 것은 남김', () async {
    final client = MockClient((req) async => req.url.path.endsWith('/b') ? http.Response('', 404) : http.Response('ok', 200));
    final r = await DriveImporter(client: client).downloadAll('T', const [DriveFile(id: 'a', name: 'a.txt'), DriveFile(id: 'b', name: 'b.txt')]);
    expect((r.files.length, r.failed, r.problem), (1, 1, DriveProblem.notFound));
  });
}
