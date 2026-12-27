import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'storage_estimate.dart';

Future<StorageEstimate?> estimateStorage() async {
  try {
    final storage = web.window.navigator.storage;
    final e = await storage.estimate().toDart;
    final persisted = (await storage.persisted().toDart).toDart;
    return StorageEstimate(usage: e.usage, quota: e.quota, persisted: persisted);
  } catch (_) {
    return null;
  }
}

Future<bool> requestPersist() async {
  try {
    return (await web.window.navigator.storage.persist().toDart).toDart;
  } catch (_) {
    return false;
  }
}
