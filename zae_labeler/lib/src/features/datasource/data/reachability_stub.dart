// lib/src/features/datasource/data/reachability_stub.dart
import 'package:http/http.dart' as http;

Future<bool> probeReachable(Uri url) async {
  try {
    await http.head(url).timeout(const Duration(seconds: 10));
    return true;
  } catch (_) {
    return false;
  }
}
