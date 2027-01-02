// lib/src/features/label/presentation/widgets/viewers/object_viewer.dart
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'text_viewer.dart' show TextPage;

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// JSON 데이터 보기: 키·값을 들여쓴 나무 모양으로 보여 주고, 안쪽 객체·배열은 접었다 펼 수 있습니다.
class ObjectViewer extends StatelessWidget {
  final Map<String, dynamic> jsonData;

  const ObjectViewer._internal({required this.jsonData});

  factory ObjectViewer.fromString(String jsonString) {
    final decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic>) throw const FormatException('Decoded data is not a JSON object.');
    return ObjectViewer._internal(jsonData: decoded);
  }

  factory ObjectViewer.fromMap(Map<String, dynamic> jsonData) => ObjectViewer._internal(jsonData: jsonData);

  @override
  Widget build(BuildContext context) {
    if (jsonData.isEmpty) return const Center(child: Icon(LucideIcons.braces));
    return TextPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [for (final e in jsonData.entries) _JsonNode(name: e.key, value: e.value, depth: 0)],
      ),
    );
  }
}

class _JsonNode extends StatefulWidget {
  final String name;
  final Object? value;
  final int depth;
  const _JsonNode({required this.name, required this.value, required this.depth});

  @override
  State<_JsonNode> createState() => _JsonNodeState();
}

class _JsonNodeState extends State<_JsonNode> {
  late bool _open = widget.depth < 2;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mono = theme.textTheme.bodyMedium?.copyWith(fontFamily: 'monospace', fontFamilyFallback: const ['Menlo', 'Consolas', 'Courier New'], height: 1.6);
    final v = widget.value;
    final keyText = Text(
      widget.name,
      style: mono?.copyWith(color: scheme.primary, fontWeight: FontWeight.w600),
    );
    final indent = EdgeInsets.only(left: widget.depth == 0 ? 0 : 6);

    if (v is Map || v is List) {
      final entries = v is Map ? [for (final e in v.entries) (e.key.toString(), e.value)] : [for (final (i, x) in (v as List).indexed) ('[$i]', x)];
      final summary = v is Map ? '{ ${entries.length} }' : '[ ${entries.length} ]';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: indent,
              child: Row(
                children: [
                  AnimatedRotation(
                    turns: _open ? 0.25 : 0,
                    duration: const Duration(milliseconds: 150),
                    child: Icon(LucideIcons.chevronRight, size: 18, color: scheme.onSurfaceVariant),
                  ),
                  keyText,
                  const SizedBox(width: 8),
                  Text(summary, style: mono?.copyWith(color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
          ),
          if (_open)
            Container(
              margin: EdgeInsets.only(left: widget.depth == 0 ? 8 : 14),
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: scheme.outlineVariant)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [for (final (k, x) in entries) _JsonNode(name: k, value: x, depth: widget.depth + 1)],
              ),
            ),
        ],
      );
    }

    final (String text, Color color) = switch (v) {
      null => ('null', scheme.outline),
      String s => ('"$s"', const Color(0xFF2E9D5B)),
      num n => ('$n', const Color(0xFFD9822B)),
      bool b => ('$b', const Color(0xFF7A5CE0)),
      _ => ('$v', scheme.onSurface),
    };
    return Padding(
      padding: indent.add(const EdgeInsets.only(left: 18)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          keyText,
          Text(':  ', style: mono?.copyWith(color: scheme.onSurfaceVariant)),
          Expanded(
            child: SelectableText(text, style: mono?.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}
