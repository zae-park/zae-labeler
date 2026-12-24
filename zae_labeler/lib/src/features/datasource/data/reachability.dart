// lib/src/features/datasource/data/reachability.dart
import 'reachability_stub.dart' if (dart.library.js_interop) 'reachability_web.dart' as impl;

/// 응답 내용은 읽지 않고, 그 주소의 서버가 응답하는지만 확인합니다.
/// 웹에서는 CORS 허용이 없어도 확인할 수 있어(no-cors), "CORS 문제"와 "주소가 닿지 않음"을 구분하는 데 씁니다.
Future<bool> probeReachable(Uri url) => impl.probeReachable(url);
