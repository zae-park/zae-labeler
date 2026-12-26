// lib/src/infra/web/storage_estimate.dart
//
// 이 사이트가 브라우저에 쓰는 저장 공간(사용량·한도·보존 여부). 웹이 아니면 null.
import 'storage_estimate_stub.dart' if (dart.library.js_interop) 'storage_estimate_web.dart' as impl;

class StorageEstimate {
  final int usage;
  final int quota;

  /// 공간이 부족해도 브라우저가 지우지 않도록 허용됐는지
  final bool persisted;
  const StorageEstimate({required this.usage, required this.quota, required this.persisted});
}

Future<StorageEstimate?> estimateStorage() => impl.estimateStorage();

/// 공간이 부족해도 지우지 말라고 브라우저에 요청합니다(허용 여부는 브라우저가 정함). 웹이 아니면 false.
Future<bool> requestPersist() => impl.requestPersist();
