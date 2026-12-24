// lib/src/features/datasource/data/drive_gateway_stub.dart
import 'drive_gateway.dart';

class _UnsupportedDriveGateway implements DriveGateway {
  @override
  bool get supported => false;

  Never _no() => throw const DriveException(DriveProblem.unsupported);

  @override
  Future<void> prepare({required String clientId}) async => _no();

  @override
  Future<String> requestToken({bool consent = false}) async => _no();

  @override
  Future<List<DriveFile>?> pick({
    required String token,
    required String apiKey,
    required String appId,
    required List<String> mimeTypes,
    String? locale,
    String? parentId,
  }) async => _no();
}

DriveGateway createDriveGateway() => _UnsupportedDriveGateway();
