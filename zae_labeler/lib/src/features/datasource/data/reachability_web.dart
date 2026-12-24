// lib/src/features/datasource/data/reachability_web.dart
import 'dart:js_interop';

import 'package:web/web.dart' as web;

Future<bool> probeReachable(Uri url) async {
  try {
    await web.window.fetch(url.toString().toJS, web.RequestInit(mode: 'no-cors', cache: 'no-store')).toDart.timeout(const Duration(seconds: 10));
    return true;
  } catch (_) {
    return false;
  }
}
