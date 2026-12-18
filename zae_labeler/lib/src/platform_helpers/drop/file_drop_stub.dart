// lib/src/platform_helpers/drop/file_drop_stub.dart
import 'file_drop.dart';

FileDropTarget createFileDropTarget() => _Unsupported();

class _Unsupported implements FileDropTarget {
  @override
  bool get supported => false;

  @override
  void Function() listen({required void Function(bool hovering) onHover, required void Function(DroppedItems items) onDrop}) => () {};
}
