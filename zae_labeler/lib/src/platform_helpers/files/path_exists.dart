// lib/src/platform_helpers/files/path_exists.dart
import 'path_exists_stub.dart' if (dart.library.io) 'path_exists_io.dart' as impl;

/// 이 기기에 그 경로의 파일이 있는지(웹은 항상 false).
Future<bool> localPathExists(String path) => impl.localPathExists(path);
