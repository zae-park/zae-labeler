// lib/src/features/datasource/application/bucket_doctor.dart
//
// 클라우드 저장소 연결을 단계별로 점검합니다(doctor).
// 주소 해석 → 목록 읽기 → 파일 형식 → 파일 내려받기(CORS) → 만료 순으로 확인하고,
// 막힌 단계에는 사용자가 누를 해결 버튼(DoctorFix)을 붙입니다.

import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/models/data/file_type.dart';
import '../domain/bucket_ref.dart';
import '../data/reachability.dart';

enum DoctorStep { address, list, files, download, expiry }

enum CheckState { waiting, running, ok, warn, fail, skipped }

enum DoctorProblem {
  /// 주소를 알아볼 수 없음
  badAddress,

  /// 서버는 응답했지만 브라우저가 읽지 못함(CORS 허용 없음, 또는 버킷 이름이 틀림)
  blocked,

  /// 서버가 응답하지 않음(주소·네트워크·NAS 외부 접속 문제)
  unreachable,

  /// 권한 없음(비공개 버킷)
  denied,

  /// 버킷이나 파일이 없음
  notFound,

  /// 버킷 리전이 다름
  wrongRegion,

  /// 그 밖의 HTTP 오류
  httpError,

  /// 응답 형식을 알 수 없음
  badResponse,

  /// 가져올 수 있는 파일이 없음
  noFiles,

  /// 일부 파일은 형식을 지원하지 않아 건너뜀
  unsupported,

  /// 파일이 너무 많아 앞부분만 가져옴
  truncated,

  /// 서명 주소가 만료됨
  expired,

  /// 서명 주소가 곧 만료됨
  expiresSoon,
}

/// 막힌 단계를 푸는 버튼
enum DoctorFix {
  /// CORS 설정 명령 복사 + 터미널 열기
  cors,

  /// 공개 읽기 명령 복사
  makePublic,

  /// 서명 주소 만드는 명령 복사 + 결과 붙여넣기
  signedUrls,

  /// 리전 고르기
  region,

  /// NAS 공유 폴더를 폴더 연결로
  folderLink,
}

class DoctorCheck {
  final DoctorStep step;
  final CheckState state;
  final DoctorProblem? problem;
  final int? count;
  final int? status;
  final DateTime? at;
  final List<DoctorFix> fixes;

  const DoctorCheck(this.step, this.state, {this.problem, this.count, this.status, this.at, this.fixes = const []});

  @override
  String toString() => 'DoctorCheck(${step.name}: ${state.name}${problem == null ? '' : ' ${problem!.name}'}${count == null ? '' : ' n=$count'})';
}

/// 점검 대상
sealed class DoctorTarget {
  const DoctorTarget();
}

class BucketTarget extends DoctorTarget {
  final BucketRef ref;
  const BucketTarget(this.ref);
}

class UrlsTarget extends DoctorTarget {
  final List<Uri> urls;
  const UrlsTarget(this.urls);
}

class DoctorReport {
  final List<DoctorCheck> checks;

  /// 가져올 수 있는(형식을 지원하는) 파일 주소
  final List<Uri> urls;
  final int totalBytes;

  /// 해결 명령을 만들 때 쓰는 버킷(파일 주소에서 알아낸 것 포함)
  final BucketRef? ref;
  final bool done;

  const DoctorReport({required this.checks, this.urls = const [], this.totalBytes = 0, this.ref, this.done = false});

  DoctorCheck of(DoctorStep s) => checks.firstWhere((c) => c.step == s);
  bool get failed => checks.any((c) => c.state == CheckState.fail);
  bool get ready => done && !failed && urls.isNotEmpty;
  int get passed => checks.where((c) => c.state == CheckState.ok || c.state == CheckState.warn || c.state == CheckState.skipped).length;
}

class BucketObject {
  final String key;
  final int size;
  const BucketObject(this.key, this.size);
}

class _Page {
  final List<BucketObject> objects;
  final String? next;
  const _Page(this.objects, this.next);
}

class _HttpFailure implements Exception {
  final DoctorProblem problem;
  final int? status;
  final String? region;
  const _HttpFailure(this.problem, {this.status, this.region});
}

String _unescapeXml(String s) =>
    s.replaceAll('&lt;', '<').replaceAll('&gt;', '>').replaceAll('&quot;', '"').replaceAll('&apos;', "'").replaceAll('&#39;', "'").replaceAll('&amp;', '&');

String? _tag(String xml, String name) {
  final m = RegExp('<$name>([\\s\\S]*?)</$name>').firstMatch(xml);
  return m == null ? null : _unescapeXml(m.group(1)!);
}

class BucketDoctor {
  final http.Client client;
  final Future<bool> Function(Uri url) probe;
  final DateTime Function() now;

  /// 한 번에 가져올 최대 파일 수
  final int maxObjects;

  BucketDoctor({http.Client? client, Future<bool> Function(Uri url)? probe, DateTime Function()? now, this.maxObjects = 50000})
    : client = client ?? http.Client(),
      probe = probe ?? probeReachable,
      now = now ?? DateTime.now;

  static const _timeout = Duration(seconds: 20);

  /// 점검을 진행하며 단계마다 보고서를 내보냅니다. 마지막 보고서는 [DoctorReport.done]이 true.
  Stream<DoctorReport> run(DoctorTarget target) async* {
    final checks = {for (final s in DoctorStep.values) s: DoctorCheck(s, CheckState.waiting)};
    BucketRef? ref;
    var urls = <Uri>[];
    var bytes = 0;
    DoctorReport snap({bool done = false}) => DoctorReport(checks: checks.values.toList(), urls: urls, totalBytes: bytes, ref: ref, done: done);
    void set(DoctorCheck c) => checks[c.step] = c;
    DoctorReport finish() {
      // 실패하면 남은 단계는 '확인 전'으로 두고, 끝까지 갔으면 해당 없는 단계를 '건너뜀'으로
      if (checks.values.any((c) => c.state == CheckState.fail)) {
        urls = const [];
      } else {
        for (final s in DoctorStep.values) {
          if (checks[s]!.state == CheckState.waiting) set(DoctorCheck(s, CheckState.skipped));
        }
      }
      return snap(done: true);
    }

    // 1. 주소
    final List<({Uri url, String name, int size})> files;
    switch (target) {
      case BucketTarget(ref: final r):
        ref = r;
        set(DoctorCheck(DoctorStep.address, CheckState.ok));

        // 2. 목록
        set(const DoctorCheck(DoctorStep.list, CheckState.running));
        yield snap();
        final listed = <BucketObject>[];
        var truncated = false;
        try {
          String? token;
          var retriedRegion = false;
          while (true) {
            _Page page;
            try {
              page = await _listPage(ref!, token);
            } on _HttpFailure catch (f) {
              // 리전이 다르면 알려 준 리전으로 한 번 더
              if (f.problem == DoctorProblem.wrongRegion && f.region != null && !retriedRegion && ref!.kind == BucketKind.s3) {
                retriedRegion = true;
                ref = ref.copyWith(region: f.region);
                continue;
              }
              rethrow;
            }
            listed.addAll(page.objects);
            token = page.next;
            if (token == null) break;
            if (listed.length >= maxObjects) {
              truncated = true;
              break;
            }
          }
        } on _HttpFailure catch (f) {
          set(_listFailure(ref!, f));
          yield finish();
          return;
        } catch (_) {
          final reachable = await probe(ref!.listUrl());
          set(
            DoctorCheck(
              DoctorStep.list,
              CheckState.fail,
              problem: reachable ? DoctorProblem.blocked : DoctorProblem.unreachable,
              fixes: reachable
                  ? const [DoctorFix.cors, DoctorFix.makePublic, DoctorFix.signedUrls]
                  : [if (ref.kind == BucketKind.compatible) DoctorFix.folderLink],
            ),
          );
          yield finish();
          return;
        }
        final objs = listed.where((o) => !o.key.endsWith('/')).toList();
        set(DoctorCheck(DoctorStep.list, truncated ? CheckState.warn : CheckState.ok, count: objs.length, problem: truncated ? DoctorProblem.truncated : null));
        files = [for (final o in objs) (url: ref.objectUrl(o.key), name: o.key.split('/').last, size: o.size)];

      case UrlsTarget(urls: final list):
        if (list.isEmpty) {
          set(const DoctorCheck(DoctorStep.address, CheckState.fail, problem: DoctorProblem.badAddress));
          yield finish();
          return;
        }
        final first = list.first;
        // 파일 주소에서 버킷과 폴더를 알아내 해결 명령에 씁니다.
        final dir = first.path.substring(0, first.path.lastIndexOf('/') + 1);
        ref = parseBucketAddress('${first.scheme}://${first.authority}$dir');
        set(DoctorCheck(DoctorStep.address, CheckState.ok, count: list.length));
        set(const DoctorCheck(DoctorStep.list, CheckState.skipped));
        files = [for (final u in list) (url: u, name: u.pathSegments.where((s) => s.isNotEmpty).lastOrNull ?? u.host, size: 0)];
    }

    // 3. 파일 형식
    final supported = files.where((f) => FileTypeX.fromFilename(f.name) != FileType.unsupported).toList();
    final skipped = files.length - supported.length;
    if (supported.isEmpty) {
      set(DoctorCheck(DoctorStep.files, CheckState.fail, problem: DoctorProblem.noFiles, count: files.length));
      yield finish();
      return;
    }
    urls = [for (final f in supported) f.url];
    bytes = supported.fold(0, (a, f) => a + f.size);
    set(
      DoctorCheck(
        DoctorStep.files,
        skipped > 0 ? CheckState.warn : CheckState.ok,
        count: supported.length,
        problem: skipped > 0 ? DoctorProblem.unsupported : null,
        status: skipped > 0 ? skipped : null,
      ),
    );

    // 4. 내려받기 — 가장 작은 파일 하나로 확인
    set(const DoctorCheck(DoctorStep.download, CheckState.running));
    yield snap();
    final sample = supported.reduce((a, b) => b.size > 0 && (a.size == 0 || b.size < a.size) ? b : a);
    final expiry = target is UrlsTarget ? _earliestExpiry(target.urls) : null;
    try {
      final resp = await client.get(sample.url).timeout(_timeout);
      if (resp.statusCode != 200) {
        final expired = expiry != null && !expiry.isAfter(now());
        final problem = switch (resp.statusCode) {
          401 || 403 when expired => DoctorProblem.expired,
          401 || 403 => DoctorProblem.denied,
          404 => DoctorProblem.notFound,
          _ => DoctorProblem.httpError,
        };
        set(
          DoctorCheck(
            DoctorStep.download,
            CheckState.fail,
            problem: problem,
            status: resp.statusCode,
            fixes: switch (problem) {
              DoctorProblem.denied || DoctorProblem.expired => [if (ref != null) DoctorFix.makePublic, if (ref != null) DoctorFix.signedUrls],
              _ => const [],
            },
          ),
        );
        yield finish();
        return;
      }
      set(const DoctorCheck(DoctorStep.download, CheckState.ok));
    } catch (_) {
      final reachable = await probe(sample.url);
      set(
        DoctorCheck(
          DoctorStep.download,
          CheckState.fail,
          problem: reachable ? DoctorProblem.blocked : DoctorProblem.unreachable,
          fixes: reachable && ref != null ? const [DoctorFix.cors] : const [],
        ),
      );
      yield finish();
      return;
    }

    // 5. 만료
    if (expiry == null) {
      set(const DoctorCheck(DoctorStep.expiry, CheckState.skipped));
    } else if (!expiry.isAfter(now())) {
      set(DoctorCheck(DoctorStep.expiry, CheckState.fail, problem: DoctorProblem.expired, at: expiry, fixes: [if (ref != null) DoctorFix.signedUrls]));
    } else if (expiry.difference(now()) < const Duration(hours: 24)) {
      set(DoctorCheck(DoctorStep.expiry, CheckState.warn, problem: DoctorProblem.expiresSoon, at: expiry, fixes: [if (ref != null) DoctorFix.makePublic]));
    } else {
      set(DoctorCheck(DoctorStep.expiry, CheckState.ok, at: expiry));
    }
    yield finish();
  }

  static DateTime? _earliestExpiry(List<Uri> urls) {
    DateTime? min;
    for (final u in urls) {
      final e = signedUrlExpiry(u);
      if (e != null && (min == null || e.isBefore(min))) min = e;
    }
    return min;
  }

  DoctorCheck _listFailure(BucketRef ref, _HttpFailure f) {
    final fixes = switch (f.problem) {
      DoctorProblem.denied => const [DoctorFix.makePublic, DoctorFix.signedUrls],
      DoctorProblem.wrongRegion => const [DoctorFix.region],
      _ => const <DoctorFix>[],
    };
    return DoctorCheck(DoctorStep.list, CheckState.fail, problem: f.problem, status: f.status, fixes: fixes);
  }

  Future<_Page> _listPage(BucketRef ref, String? token) async {
    final resp = await client.get(ref.listUrl(pageToken: token)).timeout(_timeout);
    final body = utf8.decode(resp.bodyBytes, allowMalformed: true);
    if (resp.statusCode != 200) {
      final region = resp.headers['x-amz-bucket-region'] ?? _tag(body, 'Region') ?? _regionFromEndpoint(_tag(body, 'Endpoint'));
      final code = _tag(body, 'Code') ?? '';
      final problem = switch (resp.statusCode) {
        301 || 307 => DoctorProblem.wrongRegion,
        400 when code == 'AuthorizationHeaderMalformed' || code == 'IllegalLocationConstraintException' => DoctorProblem.wrongRegion,
        401 || 403 => DoctorProblem.denied,
        404 => DoctorProblem.notFound,
        _ => DoctorProblem.httpError,
      };
      throw _HttpFailure(problem, status: resp.statusCode, region: region);
    }
    if (ref.kind == BucketKind.gcs) {
      final Object? json;
      try {
        json = jsonDecode(body);
      } catch (_) {
        throw const _HttpFailure(DoctorProblem.badResponse);
      }
      if (json is! Map) throw const _HttpFailure(DoctorProblem.badResponse);
      final items = json['items'];
      return _Page([
        if (items is List)
          for (final it in items)
            if (it is Map && it['name'] is String) BucketObject(it['name'] as String, int.tryParse('${it['size']}') ?? 0),
      ], json['nextPageToken'] as String?);
    }
    if (!body.contains('<ListBucketResult')) throw const _HttpFailure(DoctorProblem.badResponse);
    final objects = [
      for (final m in RegExp(r'<Contents>([\s\S]*?)</Contents>').allMatches(body))
        if (_tag(m.group(1)!, 'Key') case final key?) BucketObject(key, int.tryParse(_tag(m.group(1)!, 'Size') ?? '') ?? 0),
    ];
    final truncated = _tag(body, 'IsTruncated') == 'true';
    return _Page(objects, truncated ? _tag(body, 'NextContinuationToken') : null);
  }

  static String? _regionFromEndpoint(String? endpoint) {
    if (endpoint == null) return null;
    return RegExp(r's3[.-]([a-z0-9-]+)\.amazonaws\.com').firstMatch(endpoint)?.group(1);
  }
}

/// 테스트에서 바꿔 끼우는 doctor
final bucketDoctorProvider = Provider<BucketDoctor>((ref) => BucketDoctor());
