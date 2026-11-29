// lib/src/platform_helpers/files/local_file_store_factory.dart
import 'local_file_store.dart';
import 'local_file_store_io.dart' if (dart.library.js_interop) 'local_file_store_web.dart' as impl;

export 'local_file_store.dart';

/// 앱 전체가 공유하는 기본 로컬 파일 저장소(플랫폼별 구현).
/// 테스트에서는 이 대신 [MemoryLocalFileStore]를 주입하세요.
final LocalFileStore defaultLocalFileStore = impl.createDefaultLocalFileStore();
