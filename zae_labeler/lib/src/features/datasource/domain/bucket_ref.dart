// lib/src/features/datasource/domain/bucket_ref.dart
//
// 클라우드 저장소(S3·GCS·S3 호환 NAS) 주소를 해석하고, 사용자가 그대로 붙여 넣어 실행할 수 있는
// 설정 명령을 만듭니다. 서버 없이 브라우저에서 바로 읽으므로 비밀 키는 다루지 않습니다.

/// 저장소 종류
enum BucketKind { s3, gcs, compatible }

/// 버킷 + 폴더(접두어) 위치
class BucketRef {
  final BucketKind kind;
  final String bucket;

  /// 앞 `/` 없는 접두어. 비어 있으면 버킷 전체.
  final String prefix;

  /// S3 리전(모르면 null → 전역 주소 사용)
  final String? region;

  /// S3 호환 저장소 주소(`https://nas.local:9000`)
  final Uri? endpoint;

  const BucketRef({required this.kind, required this.bucket, this.prefix = '', this.region, this.endpoint});

  BucketRef copyWith({String? region}) => BucketRef(kind: kind, bucket: bucket, prefix: prefix, region: region ?? this.region, endpoint: endpoint);

  /// 사람이 읽는 주소(`s3://b/p`, `gs://b/p`, `https://nas/b/p`)
  String get display => switch (kind) {
    BucketKind.s3 => 's3://$bucket/$prefix',
    BucketKind.gcs => 'gs://$bucket/$prefix',
    BucketKind.compatible => '${endpoint!.origin}/$bucket/$prefix',
  };

  /// 경로 방식으로만 접근할 수 있는 S3 버킷(이름에 `.`이 있으면 가상 호스트 인증서가 맞지 않음)
  bool get _pathStyleS3 => bucket.contains('.');

  Uri get _base => switch (kind) {
    BucketKind.s3 when _pathStyleS3 => Uri.parse('https://s3.${region ?? 'us-east-1'}.amazonaws.com/$bucket/'),
    BucketKind.s3 => Uri.parse(region == null ? 'https://$bucket.s3.amazonaws.com/' : 'https://$bucket.s3.$region.amazonaws.com/'),
    BucketKind.gcs => Uri.parse('https://storage.googleapis.com/$bucket/'),
    BucketKind.compatible => Uri.parse('${endpoint!.origin}/$bucket/'),
  };

  /// 객체 하나의 공개 주소
  Uri objectUrl(String key) => _base.resolve(key.split('/').map(Uri.encodeComponent).join('/'));

  /// 목록 한 쪽을 읽는 주소. S3는 ListObjectsV2(XML), GCS는 JSON API.
  Uri listUrl({String? pageToken}) {
    if (kind == BucketKind.gcs) {
      return Uri.https('storage.googleapis.com', '/storage/v1/b/$bucket/o', {
        if (prefix.isNotEmpty) 'prefix': prefix,
        'maxResults': '1000',
        'fields': 'items(name,size),nextPageToken',
        if (pageToken != null) 'pageToken': pageToken,
      });
    }
    return _base.replace(
      queryParameters: {'list-type': '2', if (prefix.isNotEmpty) 'prefix': prefix, 'max-keys': '1000', if (pageToken != null) 'continuation-token': pageToken},
    );
  }

  @override
  bool operator ==(Object other) =>
      other is BucketRef && other.kind == kind && other.bucket == bucket && other.prefix == prefix && other.region == region && other.endpoint == endpoint;

  @override
  int get hashCode => Object.hash(kind, bucket, prefix, region, endpoint);

  @override
  String toString() => 'BucketRef($display${region == null ? '' : ' @$region'})';
}

final _bucketName = RegExp(r'^[a-z0-9][a-z0-9._-]{1,221}[a-z0-9]$');

String _cleanPrefix(String p) {
  var s = p;
  try {
    s = Uri.decodeComponent(s);
  } catch (_) {}
  while (s.startsWith('/')) {
    s = s.substring(1);
  }
  return s;
}

BucketRef? _ref(BucketKind kind, String bucket, String prefix, {String? region, Uri? endpoint}) {
  final b = bucket.trim().toLowerCase();
  if (!_bucketName.hasMatch(b)) return null;
  return BucketRef(kind: kind, bucket: b, prefix: _cleanPrefix(prefix), region: region, endpoint: endpoint);
}

/// 버킷 주소를 해석합니다. 지원하는 모양:
/// - `s3://b/p`, `gs://b/p`, `arn:aws:s3:::b/p`
/// - S3 가상 호스트·경로 주소, AWS 콘솔 주소
/// - `storage.googleapis.com/b/p`, `storage.cloud.google.com/b/p`, GCS 콘솔 주소
/// - 그 밖의 `http(s)://host[:port]/b/p` → S3 호환(NAS·MinIO 등)
/// - 버킷 이름만 → [hint] 종류로
BucketRef? parseBucketAddress(String input, {BucketKind hint = BucketKind.s3}) {
  final s = input.trim();
  if (s.isEmpty || s.contains(RegExp(r'\s'))) return null;

  final scheme = RegExp(r'^(s3|gs)://([^/]+)/?(.*)$').firstMatch(s);
  if (scheme != null) {
    return _ref(scheme[1] == 'gs' ? BucketKind.gcs : BucketKind.s3, scheme[2]!, scheme[3]!);
  }
  final arn = RegExp(r'^arn:aws:s3:::([^/]+)/?(.*)$').firstMatch(s);
  if (arn != null) return _ref(BucketKind.s3, arn[1]!, arn[2]!);

  if (!s.startsWith('http://') && !s.startsWith('https://')) {
    final i = s.indexOf('/');
    return i < 0 ? _ref(hint, s, '') : _ref(hint, s.substring(0, i), s.substring(i + 1));
  }

  final uri = Uri.tryParse(s);
  if (uri == null || uri.host.isEmpty) return null;
  final host = uri.host.toLowerCase();
  final segs = uri.pathSegments;
  String rest(int from) => segs.length > from ? segs.sublist(from).join('/') : '';

  // AWS 콘솔: /s3/buckets/<b>?region=..&prefix=..  ·  /s3/object/<b>?prefix=<key>
  if (host.endsWith('console.aws.amazon.com')) {
    final i = segs.indexWhere((x) => x == 'buckets' || x == 'object');
    if (i < 0 || segs.length <= i + 1) return null;
    final q = uri.queryParameters;
    var prefix = q['prefix'] ?? '';
    if (segs[i] == 'object' && prefix.contains('/')) prefix = prefix.substring(0, prefix.lastIndexOf('/') + 1);
    return _ref(BucketKind.s3, segs[i + 1], prefix, region: q['region']);
  }

  // S3: b.s3.amazonaws.com · b.s3.<r>.amazonaws.com · b.s3-<r>.amazonaws.com · s3.<r>.amazonaws.com/b
  if (host.endsWith('.amazonaws.com')) {
    final m = RegExp(r'^(?:(.+)\.)?s3(?:[.-]([a-z0-9-]+))?(?:\.dualstack)?\.amazonaws\.com$').firstMatch(host);
    if (m == null) return null;
    var region = m[2];
    if (region == 'website' || region == 'external-1') region = null;
    final vhost = m[1];
    if (vhost != null) return _ref(BucketKind.s3, vhost, uri.path, region: region);
    if (segs.isEmpty || segs.first.isEmpty) return null;
    return _ref(BucketKind.s3, segs.first, rest(1), region: region);
  }

  // GCS 콘솔: /storage/browser/<b>/<p> (· _details/<b>/<key>), 끝의 `;tab=..` 제거
  if (host == 'console.cloud.google.com') {
    final i = segs.indexOf('browser');
    if (i < 0) return null;
    var parts = segs.sublist(i + 1).map((x) => x.split(';').first).where((x) => x.isNotEmpty).toList();
    var isObject = false;
    if (parts.isNotEmpty && parts.first == '_details') {
      parts = parts.sublist(1);
      isObject = true;
    }
    if (parts.isEmpty) return null;
    var tail = parts.sublist(1);
    if (isObject && tail.isNotEmpty) tail = tail.sublist(0, tail.length - 1);
    final prefix = tail.isEmpty ? (uri.queryParameters['prefix'] ?? '') : '${tail.join('/')}/';
    return _ref(BucketKind.gcs, parts.first, prefix);
  }

  // GCS: storage.googleapis.com/b/p · storage.cloud.google.com/b/p · b.storage.googleapis.com/p
  if (host == 'storage.googleapis.com' || host == 'storage.cloud.google.com') {
    if (segs.isEmpty || segs.first.isEmpty) return null;
    if (segs.first == 'storage' && segs.length > 3 && segs[1] == 'v1' && segs[2] == 'b') {
      return _ref(BucketKind.gcs, segs[3], uri.queryParameters['prefix'] ?? '');
    }
    return _ref(BucketKind.gcs, segs.first, rest(1));
  }
  if (host.endsWith('.storage.googleapis.com')) {
    return _ref(BucketKind.gcs, host.substring(0, host.length - '.storage.googleapis.com'.length), uri.path);
  }

  // 그 밖: S3 호환 저장소(경로 방식)
  if (segs.isEmpty || segs.first.isEmpty) return null;
  return _ref(
    BucketKind.compatible,
    segs.first,
    rest(1),
    endpoint: Uri(scheme: uri.scheme, host: uri.host, port: uri.hasPort ? uri.port : null),
  );
}

/// 붙여 넣은 글에서 http(s) 주소만 골라 냅니다(명령 출력, CSV, 따옴표 등이 섞여 있어도 됨).
List<Uri> extractUrls(String text) {
  final out = <Uri>[];
  final seen = <String>{};
  for (final m in RegExp(r'''https?://[^\s"'<>`,;]+''').allMatches(text)) {
    var raw = m.group(0)!;
    while (raw.endsWith(')') || raw.endsWith(']') || raw.endsWith('.')) {
      raw = raw.substring(0, raw.length - 1);
    }
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.host.isEmpty) continue;
    if (seen.add(uri.toString())) out.add(uri);
  }
  return out;
}

/// 입력이 버킷 주소가 아니라 파일 주소 목록인지(여러 줄이거나 서명이 붙은 주소)
bool looksLikeUrlList(String text) {
  final urls = extractUrls(text);
  if (urls.length > 1) return true;
  return urls.length == 1 && signedUrlExpiry(urls.first) != null;
}

/// 서명된 주소의 만료 시각. 서명이 없으면 null.
DateTime? signedUrlExpiry(Uri url) {
  final q = {for (final e in url.queryParameters.entries) e.key.toLowerCase(): e.value};
  DateTime? amzDate(String? v) {
    final m = RegExp(r'^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})Z$').firstMatch(v ?? '');
    if (m == null) return null;
    int g(int i) => int.parse(m[i]!);
    return DateTime.utc(g(1), g(2), g(3), g(4), g(5), g(6));
  }

  for (final p in ['x-amz', 'x-goog']) {
    final at = amzDate(q['$p-date']);
    final secs = int.tryParse(q['$p-expires'] ?? '');
    if (at != null && secs != null) return at.add(Duration(seconds: secs));
  }
  // S3 SigV2 · GCS V2: Expires=<epoch 초>
  final epoch = int.tryParse(q['expires'] ?? '');
  if (epoch != null && (q.containsKey('signature') || q.containsKey('awsaccesskeyid') || q.containsKey('googleaccessid'))) {
    return DateTime.fromMillisecondsSinceEpoch(epoch * 1000, isUtc: true);
  }
  // Azure SAS: se=2026-12-31T00:00:00Z
  if (q.containsKey('sig') && q['se'] != null) return DateTime.tryParse(q['se']!)?.toUtc();
  return null;
}

// ─────────────────────────────────────────────────────────────────────────────
// 복사해서 실행하는 설정 명령
// ─────────────────────────────────────────────────────────────────────────────

/// 이 앱이 열리는 주소들(CORS 허용 목록). 지금 열린 주소를 맨 앞에 둡니다.
List<String> appOrigins(String? current) {
  const known = ['https://zae-labeler.web.app', 'https://zae-labeler.firebaseapp.com', 'https://zae-labeler-dev.web.app'];
  final cur = current == null || current.isEmpty || current == 'null' ? null : current;
  return [
    ?cur,
    for (final o in known)
      if (o != cur) o,
  ];
}

String _json(List<String> xs) => '[${xs.map((x) => '"$x"').join(',')}]';

String _endpointFlag(BucketRef b) => b.kind == BucketKind.compatible ? ' --endpoint-url ${b.endpoint!.origin}' : '';

/// 브라우저가 파일을 읽을 수 있게 하는 CORS 설정 명령.
String corsCommand(BucketRef b, List<String> origins) {
  if (b.kind == BucketKind.gcs) {
    final cfg = '[{"origin":${_json(origins)},"method":["GET","HEAD"],"responseHeader":["Content-Type","Content-Length"],"maxAgeSeconds":3600}]';
    return "echo '$cfg' > zae-cors.json && gcloud storage buckets update gs://${b.bucket} --cors-file=zae-cors.json";
  }
  final cfg = '{"CORSRules":[{"AllowedOrigins":${_json(origins)},"AllowedMethods":["GET","HEAD"],"AllowedHeaders":["*"],"MaxAgeSeconds":3600}]}';
  return "aws s3api put-bucket-cors --bucket ${b.bucket}${_endpointFlag(b)} --cors-configuration '$cfg'";
}

/// 버킷(또는 폴더)을 누구나 읽고 목록을 볼 수 있게 여는 명령.
String publicReadCommand(BucketRef b) {
  if (b.kind == BucketKind.gcs) {
    return 'gcloud storage buckets add-iam-policy-binding gs://${b.bucket} --member=allUsers --role=roles/storage.objectViewer';
  }
  final res = b.prefix.isEmpty ? 'arn:aws:s3:::${b.bucket}/*' : 'arn:aws:s3:::${b.bucket}/${b.prefix}*';
  final list = b.prefix.isEmpty
      ? '{"Effect":"Allow","Principal":"*","Action":"s3:ListBucket","Resource":"arn:aws:s3:::${b.bucket}"}'
      : '{"Effect":"Allow","Principal":"*","Action":"s3:ListBucket","Resource":"arn:aws:s3:::${b.bucket}","Condition":{"StringLike":{"s3:prefix":"${b.prefix}*"}}}';
  final policy = '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":"*","Action":"s3:GetObject","Resource":"$res"},$list]}';
  final ep = _endpointFlag(b);
  final unblock = b.kind == BucketKind.s3
      ? 'aws s3api put-public-access-block --bucket ${b.bucket} --public-access-block-configuration '
            'BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=false,RestrictPublicBuckets=false && '
      : '';
  return "${unblock}aws s3api put-bucket-policy --bucket ${b.bucket}$ep --policy '$policy'";
}

/// 비공개 버킷의 파일마다 기간 한정 주소를 만들어 출력하는 명령(최대 7일).
String signedUrlsCommand(BucketRef b, {String serviceAccount = 'SERVICE_ACCOUNT_EMAIL'}) {
  if (b.kind == BucketKind.gcs) {
    return 'gcloud storage sign-url "gs://${b.bucket}/${b.prefix}**" --duration=7d --impersonate-service-account=$serviceAccount';
  }
  final ep = _endpointFlag(b);
  final prefix = b.prefix.isEmpty ? '' : " --prefix '${b.prefix}'";
  return "aws s3api list-objects-v2 --bucket ${b.bucket}$ep$prefix --query 'Contents[].Key' --output text | tr '\\t' '\\n' | "
      "grep -v '/\$' | while read -r k; do aws s3 presign \"s3://${b.bucket}/\$k\"$ep --expires-in 604800; done";
}

/// 명령을 붙여 넣을 브라우저 터미널(로그인만 하면 도구가 이미 설치되어 있음)
Uri? cloudShellUrl(BucketRef b) => switch (b.kind) {
  BucketKind.s3 => Uri.parse('https://console.aws.amazon.com/cloudshell/home${b.region == null ? '' : '?region=${b.region}'}'),
  BucketKind.gcs => Uri.parse('https://shell.cloud.google.com/?show=terminal'),
  BucketKind.compatible => null,
};

/// 콘솔의 버킷 권한 화면
Uri? consolePermissionsUrl(BucketRef b) => switch (b.kind) {
  BucketKind.s3 => Uri.parse('https://s3.console.aws.amazon.com/s3/buckets/${b.bucket}?tab=permissions${b.region == null ? '' : '&region=${b.region}'}'),
  BucketKind.gcs => Uri.parse('https://console.cloud.google.com/storage/browser/${b.bucket};tab=permissions'),
  BucketKind.compatible => b.endpoint,
};

/// 버킷 목록을 보여 주는 콘솔 첫 화면(주소 찾기 안내용)
Uri? consoleHomeUrl(BucketKind kind) => switch (kind) {
  BucketKind.s3 => Uri.parse('https://s3.console.aws.amazon.com/s3/buckets'),
  BucketKind.gcs => Uri.parse('https://console.cloud.google.com/storage/browser'),
  BucketKind.compatible => null,
};
