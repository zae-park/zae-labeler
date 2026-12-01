// lib/src/features/data/services/data_loader.dart
import '../../../platform_helpers/files/local_file_store.dart';
import 'data_loader_interface.dart';

// 웹이면 web 구현, 아니면 io 구현을 끼웁니다.
import 'data_loader_io.dart' if (dart.library.js_interop) 'data_loader_web.dart' as platform;

/// 플랫폼에 맞는 DataLoader 인스턴스를 돌려주는 팩토리
/// [files]: 경로·base64가 없는 데이터의 원본을 찾을 기기 내 저장소(비우면 앱 기본 저장소)
DataLoader createDataLoader({LocalFileStore? files}) => platform.createDataLoader(files: files);
