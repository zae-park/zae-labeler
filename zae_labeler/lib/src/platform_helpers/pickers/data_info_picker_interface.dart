// lib/src/platform_helpers/pickers/data_info_picker_interface.dart
import 'package:zae_labeler/src/core/models/data/data_info.dart';

abstract class DataInfoPicker {
  /// [extensions]를 주면 그 확장자 파일만 고를 수 있게 합니다(라벨링 종류에 맞는 형식).
  Future<List<DataInfo>> pick({List<String>? extensions});
}
