// lib/src/infra/files/path_exists_io.dart
import 'dart:io';

Future<bool> localPathExists(String path) async {
  try {
    return await File(path).exists();
  } catch (_) {
    return false;
  }
}
