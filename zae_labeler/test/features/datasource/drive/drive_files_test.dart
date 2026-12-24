// test/features/datasource/drive/drive_files_test.dart
//
// Drive REST 도우미: 프로젝트 폴더 찾기·만들기, 목록, 올리기(멀티파트), 공유, 링크 공유.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:zae_labeler/src/features/datasource/data/drive_files.dart';
import 'package:zae_labeler/src/features/datasource/data/drive_gateway.dart';

void main() {
  test('파일 이름에서 dataId를 읽는다', () {
    expect(driveDataIdOf('d1__cat.png'), 'd1');
    expect(driveDataIdOf('a__b__c.png'), 'a');
    expect(driveDataIdOf('plain.png'), isNull);
    expect(driveDataIdOf('__x.png'), isNull);
  });

  test('프로젝트 폴더가 없으면 ZAE Labeler 아래에 만들고, 있으면 그대로 쓴다', () async {
    final calls = <http.Request>[];
    final created = <Map>[];
    var projectExists = false;
    final api = DriveFilesApi(
      client: MockClient((req) async {
        calls.add(req);
        if (req.method == 'GET') {
          final q = req.url.queryParameters['q']!;
          if (q.contains("key='zaeProject'")) {
            final files = projectExists
                ? [
                    {'id': 'proj'},
                  ]
                : [];
            return http.Response(jsonEncode({'files': files}), 200);
          }
          return http.Response(jsonEncode({'files': []}), 200);
        }
        final body = jsonDecode(req.body) as Map;
        created.add(body);
        return http.Response(jsonEncode({'id': body['parents'] == null ? 'root' : 'proj'}), 200);
      }),
    );
    expect(await api.ensureProjectFolder('t', projectId: 'p1', projectName: 'Pets'), 'proj');
    expect(created.map((c) => c['name']), ['ZAE Labeler', 'Pets']);
    expect(created.last['parents'], ['root']);
    expect(created.last['appProperties'], {'zaeProject': 'p1'});
    expect(calls.first.headers['Authorization'], 'Bearer t');

    projectExists = true;
    created.clear();
    expect(await api.ensureProjectFolder('t', projectId: 'p1', projectName: 'Pets'), 'proj');
    expect(created, isEmpty);
  });

  test('목록은 데이터 파일만 dataId로 모으고 다음 쪽까지 읽는다. 토큰이 없으면 API 키로 읽는다', () async {
    final seen = <Uri>[];
    final api = DriveFilesApi(
      apiKey: 'KEY',
      client: MockClient((req) async {
        seen.add(req.url);
        if (req.url.queryParameters['pageToken'] == null) {
          return http.Response(
            jsonEncode({
              'nextPageToken': 'n2',
              'files': [
                {'id': 'f1', 'name': 'd1__a.png', 'size': '12'},
                {'id': 'fx', 'name': 'notes.txt'},
              ],
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'files': [
              {'id': 'f2', 'name': 'd2__b.png'},
            ],
          }),
          200,
        );
      }),
    );
    final out = await api.list('folder');
    expect(out.keys, ['d1', 'd2']);
    expect(out['d1']!.size, 12);
    expect(seen.first.queryParameters['key'], 'KEY');
    expect(seen.last.queryParameters['pageToken'], 'n2');
  });

  test('올리기: 새 파일은 이름 `<dataId>__<이름>`과 폴더로, 있던 파일은 내용만 바꾼다', () async {
    final reqs = <http.Request>[];
    final api = DriveFilesApi(
      client: MockClient((req) async {
        reqs.add(req);
        return http.Response(jsonEncode({'id': 'new'}), 200);
      }),
    );
    await api.upload('t', 'folder', dataId: 'd1', fileName: 'sub/cat.png', bytes: Uint8List.fromList([1, 2, 3]), mimeType: 'image/png');
    final body = latin1.decode(reqs.last.bodyBytes);
    expect(reqs.last.method, 'POST');
    expect(reqs.last.url.queryParameters['uploadType'], 'multipart');
    expect(body, contains('"name":"d1__cat.png"'));
    expect(body, contains('"parents":["folder"]'));
    expect(body, contains('Content-Type: image/png'));

    await api.upload('t', 'folder', dataId: 'd1', fileName: 'cat.png', bytes: Uint8List(1), replaceFileId: 'f9');
    expect(reqs.last.method, 'PATCH');
    expect(reqs.last.url.path, '/upload/drive/v3/files/f9');
  });

  test('공유: 이메일 보기 권한(알림 메일 없음), 링크 공유 켜고 끄기', () async {
    final reqs = <http.Request>[];
    final api = DriveFilesApi(
      client: MockClient((req) async {
        reqs.add(req);
        if (req.method == 'GET') {
          return http.Response(
            jsonEncode({
              'permissions': [
                {'id': 'p1', 'type': 'user'},
                {'id': 'anyoneWithLink', 'type': 'anyone'},
              ],
            }),
            200,
          );
        }
        if (req.method == 'DELETE') return http.Response('', 204);
        return http.Response(jsonEncode({'id': 'x'}), 200);
      }),
    );
    await api.shareWith('t', 'folder', 'bob@example.com');
    expect(reqs.last.url.queryParameters['sendNotificationEmail'], 'false');
    expect(jsonDecode(reqs.last.body), {'type': 'user', 'role': 'reader', 'emailAddress': 'bob@example.com'});

    await api.setPublic('t', 'folder', true);
    expect(jsonDecode(reqs.last.body), {'type': 'anyone', 'role': 'reader'});

    await api.setPublic('t', 'folder', false);
    expect(reqs.last.method, 'DELETE');
    expect(reqs.last.url.path, '/drive/v3/files/folder/permissions/anyoneWithLink');
  });

  test('오류: 저장 공간 가득·권한 없음을 구분한다', () async {
    final api = DriveFilesApi(
      client: MockClient(
        (req) async => http.Response(
          jsonEncode({
            'error': {
              'errors': [
                {'reason': 'storageQuotaExceeded'},
              ],
            },
          }),
          403,
        ),
      ),
    );
    await expectLater(
      api.upload('t', 'f', dataId: 'd', fileName: 'a.png', bytes: Uint8List(1)),
      throwsA(isA<DriveException>().having((e) => e.problem, 'problem', DriveProblem.quotaExceeded)),
    );
    expect(driveFilesProblemOf(401, ''), DriveProblem.noPermission);
    expect(driveFilesProblemOf(404, ''), DriveProblem.notFound);
  });
}
