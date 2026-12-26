// 운영 배포 뒤 사이트 주소를 IndexNow로 알립니다(Bing·Naver 등 참여 검색엔진이 공유).
// 사용: dart run tool/indexnow.dart [build/web]
// 실패해도 배포를 막지 않도록 workflow에서 continue-on-error로 부릅니다.
import 'dart:convert';
import 'dart:io';

import 'gen_site.dart';

Future<void> main(List<String> args) async {
  final dir = args.isNotEmpty ? args.first : 'build/web';
  final sitemap = File('$dir/sitemap.xml');
  if (!sitemap.existsSync()) {
    stderr.writeln('sitemap.xml이 없습니다: ${sitemap.path} (먼저 dart run tool/gen_site.dart)');
    exit(1);
  }
  final urls = sitemapLocs(sitemap.readAsStringSync());
  final client = HttpClient();
  try {
    final req = await client.postUrl(Uri.parse('https://api.indexnow.org/indexnow'));
    req.headers.contentType = ContentType('application', 'json', charset: 'utf-8');
    req.write(jsonEncode(indexNowPayload(urls)));
    final res = await req.close();
    final body = await res.transform(utf8.decoder).join();
    stdout.writeln('IndexNow: 주소 ${urls.length}개 → HTTP ${res.statusCode} $body');
    // 200(받음)·202(확인 대기)가 정상. 그 밖은 실패로 알림.
    if (res.statusCode != 200 && res.statusCode != 202) exit(2);
  } finally {
    client.close();
  }
}
