// lib/src/features/agent/logic/agent_tool_handler.dart
//
// 에이전트(Claude·Cursor 등)가 브릿지로 부른 도구를 이 탭의 데이터로 처리합니다.
// 결과는 MCP CallToolResult 형태({content: [...], isError?})입니다.
//
// 에이전트가 저장한 라벨은 검수 표시를 "AI 제안"으로 남겨 사람이 확인하도록 합니다.
// 사람이 "확인"한 항목은 에이전트가 덮어쓰지 않습니다.
import 'dart:convert';
import 'dart:typed_data';

import '../../../core/models/data/data_info.dart';
import '../../../core/models/data/file_type.dart';
import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../../utils/cross_pairing.dart';
import '../../label/use_cases/label_use_cases.dart';
import '../../review/logic/project_stats.dart';

typedef ReadBytes = Future<Uint8List> Function(DataInfo info);
typedef Downscale = Future<(Uint8List, String)> Function(Uint8List bytes, String mimeType);
typedef MarkReview = Future<void> Function(String projectId, Map<String, ReviewMark?> marks);

/// 도구 호출 실패(에이전트에게 그대로 보여 줄 문장).
class AgentToolError implements Exception {
  final String message;
  const AgentToolError(this.message);
  @override
  String toString() => message;
}

/// 에이전트가 쓰는 라벨 형식 설명(브릿지의 LABEL_FORMATS와 같은 내용).
String agentLabelFormat(LabelingMode mode) => switch (mode) {
  LabelingMode.singleClassification => '{"class": "<one class>"}',
  LabelingMode.multiClassification => '{"classes": ["<class>", ...]}',
  LabelingMode.crossClassification => '{"relation": "<class>"} (the item is a pair of files; the class describes their relation)',
  LabelingMode.boundingBox =>
    '{"boxes": [{"class": "<class>", "x": 0.1, "y": 0.2, "w": 0.3, "h": 0.4}, ...]} — fractions of image width/height, x,y = top-left corner',
  LabelingMode.singleClassSegmentation || LabelingMode.multiClassSegmentation => 'not supported through the agent yet',
};

bool agentSupportsMode(LabelingMode mode) => switch (mode) {
  LabelingMode.singleClassSegmentation || LabelingMode.multiClassSegmentation => false,
  _ => true,
};

class AgentToolHandler {
  final Future<List<Project>> Function() projects;
  final LabelUseCases labels;
  final ReadBytes readBytes;
  final Downscale downscale;
  final MarkReview markReview;

  /// 라벨이 바뀐 프로젝트(진행률·검수 화면 새로 고침용)
  final void Function(String projectId) onLabelsChanged;

  /// 한 번에 저장할 수 있는 최대 라벨 수
  static const maxBatch = 200;

  AgentToolHandler({
    required this.projects,
    required this.labels,
    required this.readBytes,
    required this.downscale,
    required this.markReview,
    required this.onLabelsChanged,
  });

  /// [agentName]은 AI 제안 표시에 남길 에이전트 이름.
  Future<Map<String, dynamic>> call(String tool, Map<String, dynamic> args, {String agentName = ''}) async {
    try {
      return switch (tool) {
        'list_projects' => _text(await _listProjects()),
        'get_project' => _text(await _getProject(args)),
        'list_items' => _text(await _listItems(args)),
        'get_item' => await _getItem(args),
        'set_label' => _text(await _setLabels(args, [args], agentName)),
        'set_labels' => _text(await _setLabels(args, _list(args['labels'], 'labels'), agentName)),
        _ => throw AgentToolError('Unknown tool: $tool'),
      };
    } on AgentToolError catch (e) {
      return error(e.message);
    } catch (e) {
      return error('zae-labeler failed: $e');
    }
  }

  static Map<String, dynamic> error(String message) => {
    'isError': true,
    'content': [
      {'type': 'text', 'text': message},
    ],
  };

  static Map<String, dynamic> _text(Object json) => {
    'content': [
      {'type': 'text', 'text': jsonEncode(json)},
    ],
  };

  // ── 도구 ──────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> _listProjects() async {
    final out = <Map<String, dynamic>>[];
    for (final p in await projects()) {
      final stats = computeProjectStats(p, await labels.loadAll(p.id));
      out.add({
        'project_id': p.id,
        'name': p.name,
        'mode': p.mode.name,
        'classes': p.classes,
        'items': stats.total,
        'labeled': stats.complete + stats.warning,
        'unlabeled': stats.incomplete,
        'agent_can_label': agentSupportsMode(p.mode),
      });
    }
    return out;
  }

  Future<Map<String, dynamic>> _getProject(Map<String, dynamic> args) async {
    final p = await _project(args);
    final stats = computeProjectStats(p, await labels.loadAll(p.id));
    return {
      'project_id': p.id,
      'name': p.name,
      'mode': p.mode.name,
      'classes': p.classes,
      'label_format': agentLabelFormat(p.mode),
      'agent_can_label': agentSupportsMode(p.mode),
      'items': stats.total,
      'labeled': stats.complete + stats.warning,
      'unlabeled': stats.incomplete,
      'review': {'approved': stats.approved, 'needs_fix': stats.needsFix, 'ai_suggested': stats.aiSuggested},
      if (p.mode == LabelingMode.crossClassification) 'note': 'Each item is a pair of files (item_id = pair id).',
    };
  }

  Future<Map<String, dynamic>> _listItems(Map<String, dynamic> args) async {
    final p = await _project(args);
    final all = await labels.loadAll(p.id);
    final byId = {for (final m in all) m.dataId: m};
    final stats = computeProjectStats(p, all);
    final filter = (args['filter'] as String?) ?? 'unlabeled';
    final items = stats.items
        .where(
          (i) => switch (filter) {
            'all' => true,
            'unlabeled' => i.status == LabelStatus.incomplete,
            'needs_fix' => i.mark?.status == ReviewStatus.needsFix,
            'ai_suggested' => i.mark?.status == ReviewStatus.aiSuggested,
            _ => throw AgentToolError('Unknown filter "$filter". Use unlabeled, all, needs_fix or ai_suggested.'),
          },
        )
        .toList();
    final offset = _int(args['offset'], 0).clamp(0, items.length);
    final limit = _int(args['limit'], 50).clamp(1, maxBatch);
    final page = items.skip(offset).take(limit);
    return {
      'total': items.length,
      'offset': offset,
      'items': [for (final i in page) _itemJson(i, byId[i.id])],
      if (offset + limit < items.length) 'next_offset': offset + limit,
    };
  }

  Future<Map<String, dynamic>> _getItem(Map<String, dynamic> args) async {
    final p = await _project(args);
    final itemId = _str(args, 'item_id');
    final all = await labels.loadAll(p.id);
    final stats = computeProjectStats(p, all);
    final item = stats.items.where((i) => i.id == itemId).firstOrNull ?? (throw AgentToolError('No item "$itemId" in this project.'));
    final current = all.where((m) => m.dataId == itemId).firstOrNull;

    final files = _filesOf(p, itemId);
    final content = <Map<String, dynamic>>[
      {
        'type': 'text',
        'text': jsonEncode({
          ..._itemJson(item, current),
          'mode': p.mode.name,
          'classes': p.classes,
          'label_format': agentLabelFormat(p.mode),
          if (files.length == 2) 'files': 'The first file is the source, the second the target of the pair.',
        }),
      },
    ];
    for (final info in files) {
      content.addAll(await _fileContent(info));
    }
    return {'content': content};
  }

  Future<Map<String, dynamic>> _setLabels(Map<String, dynamic> args, List<Object?> entries, String agentName) async {
    final p = await _project(args);
    if (!agentSupportsMode(p.mode)) throw AgentToolError('${p.mode.name} projects cannot be labeled through the agent yet.');
    if (entries.isEmpty) throw const AgentToolError('No labels given.');
    if (entries.length > maxBatch) throw AgentToolError('At most $maxBatch labels per call.');

    final infos = {for (final d in p.dataInfos) d.id: d};
    final pairs = p.mode == LabelingMode.crossClassification
        ? {for (final c in generateCrossPairs(infos.keys.toList())) c.pairId: c}
        : const <String, CrossDataPair>{};

    final saved = <String>[];
    final failed = <Map<String, String>>[];
    for (final raw in entries) {
      final entry = raw is Map ? Map<String, dynamic>.from(raw) : const <String, dynamic>{};
      final itemId = entry['item_id'];
      try {
        if (itemId is! String || itemId.isEmpty) throw const AgentToolError('item_id is required.');
        if (p.review[itemId]?.status == ReviewStatus.approved) {
          throw const AgentToolError('A person already approved this label; it was not changed.');
        }
        final label = entry['label'];
        if (label is! Map) throw const AgentToolError('label must be an object.');
        final model = _buildLabel(p, itemId, Map<String, dynamic>.from(label), infos, pairs);
        await labels.save(projectId: p.id, dataId: itemId, dataPath: infos[itemId]?.filePath ?? '', model: model);
        saved.add(itemId);
      } on AgentToolError catch (e) {
        failed.add({'item_id': '${itemId ?? ''}', 'error': e.message});
      }
    }
    if (saved.isNotEmpty) {
      final name = agentName.isEmpty ? 'agent' : agentName;
      await markReview(p.id, {for (final id in saved) id: ReviewMark(ReviewStatus.aiSuggested, name)});
      onLabelsChanged(p.id);
    }
    if (saved.isEmpty && failed.length == 1) throw AgentToolError(failed.single['error']!);
    return {'saved': saved.length, if (failed.isNotEmpty) 'failed': failed, 'note': 'Saved labels are marked "AI suggestion" for a person to review.'};
  }

  // ── 라벨 변환 ──────────────────────────────────────────────────────────────

  LabelModel _buildLabel(Project p, String itemId, Map<String, dynamic> j, Map<String, DataInfo> infos, Map<String, CrossDataPair> pairs) {
    final classes = p.classes.toSet();
    String cls(Object? v, String field) {
      if (v is! String || v.isEmpty) throw AgentToolError('"$field" must be a class name.');
      if (!classes.contains(v)) throw AgentToolError('"$v" is not a class of this project. Classes: ${p.classes.join(', ')}');
      return v;
    }

    final now = DateTime.now();
    if (p.mode != LabelingMode.crossClassification && !infos.containsKey(itemId)) throw AgentToolError('No item "$itemId" in this project.');
    final path = infos[itemId]?.filePath;

    switch (p.mode) {
      case LabelingMode.singleClassification:
        return SingleClassificationLabelModel(dataId: itemId, dataPath: path, label: cls(j['class'], 'class'), labeledAt: now);
      case LabelingMode.multiClassification:
        final list = j['classes'];
        if (list is! List || list.isEmpty) throw const AgentToolError('"classes" must be a non-empty list.');
        return MultiClassificationLabelModel(dataId: itemId, dataPath: path, label: {for (final c in list) cls(c, 'classes')}, labeledAt: now);
      case LabelingMode.crossClassification:
        final pair = pairs[itemId] ?? (throw AgentToolError('No pair "$itemId" in this project.'));
        return CrossClassificationLabelModel(
          dataId: itemId,
          label: pair.copyWith(relation: cls(j['relation'], 'relation')),
          labeledAt: now,
        );
      case LabelingMode.boundingBox:
        final list = j['boxes'];
        if (list is! List) throw const AgentToolError('"boxes" must be a list (use [] for an image with nothing to box).');
        final boxes = <BoundingBox>[];
        for (final b in list) {
          if (b is! Map) throw const AgentToolError('Each box must be an object.');
          double n(String k) {
            final v = b[k];
            if (v is! num || !v.isFinite) throw AgentToolError('Box "$k" must be a number between 0 and 1.');
            return v.toDouble();
          }

          final x = n('x'), y = n('y'), w = n('w'), h = n('h');
          if (w <= 0 || h <= 0) throw const AgentToolError('Box w and h must be greater than 0.');
          if (x < -0.01 || y < -0.01 || x + w > 1.01 || y + h > 1.01) {
            throw const AgentToolError('Box coordinates are fractions of the image size (0 to 1); this box is outside the image.');
          }
          boxes.add(BoundingBox.fromCorners(cls(b['class'], 'class'), x, y, x + w, y + h));
        }
        return BoundingBoxLabelModel(dataId: itemId, dataPath: path, label: boxes, labeledAt: now);
      case LabelingMode.singleClassSegmentation || LabelingMode.multiClassSegmentation:
        throw const AgentToolError('Segmentation cannot be labeled through the agent yet.');
    }
  }

  /// 저장된 라벨 → 에이전트 형식.
  static Object? agentLabelOf(LabelModel? m) {
    if (m == null || !m.isLabeled) return null;
    if (m is SingleClassificationLabelModel) return {'class': m.label};
    if (m is MultiClassificationLabelModel) return {'classes': (m.label ?? const <String>{}).toList()..sort()};
    if (m is CrossClassificationLabelModel) return {'relation': m.label?.relation ?? ''};
    if (m is BoundingBoxLabelModel) {
      return {
        'boxes': [
          for (final b in m.boxes) {'class': b.classLabel, 'x': b.x, 'y': b.y, 'w': b.w, 'h': b.h},
        ],
      };
    }
    return {'counts': classCountsOf(m)};
  }

  // ── 도우미 ────────────────────────────────────────────────────────────────

  Map<String, dynamic> _itemJson(ReviewItem i, LabelModel? label) => {
    'item_id': i.id,
    'name': i.name,
    'status': switch (i.status) {
      LabelStatus.complete => 'labeled',
      LabelStatus.warning => 'labeled_with_problems',
      LabelStatus.incomplete => 'unlabeled',
    },
    if (agentLabelOf(label) case final l?) 'label': l,
    if (i.mark case final m?)
      'review': switch (m.status) {
        ReviewStatus.approved => 'approved',
        ReviewStatus.needsFix => 'needs_fix',
        ReviewStatus.aiSuggested => 'ai_suggested',
      },
    if (i.mark case ReviewMark(status: ReviewStatus.needsFix, :final note) when note.isNotEmpty) 'reviewer_note': note,
  };

  List<DataInfo> _filesOf(Project p, String itemId) {
    final infos = {for (final d in p.dataInfos) d.id: d};
    if (p.mode == LabelingMode.crossClassification) {
      final pair = generateCrossPairs(infos.keys.toList()).where((c) => c.pairId == itemId).firstOrNull;
      return pair == null ? const [] : [infos[pair.sourceId]!, infos[pair.targetId]!];
    }
    return [?infos[itemId]];
  }

  Future<List<Map<String, dynamic>>> _fileContent(DataInfo info) async {
    final Uint8List bytes;
    try {
      bytes = await readBytes(info);
    } catch (e) {
      return [
        {'type': 'text', 'text': '${info.fileName}: could not read the file in the browser ($e). The user may need to reconnect the data folder.'},
      ];
    }
    final type = FileTypeX.fromFilename(info.fileName);
    if (type == FileType.image) {
      final mime = info.mimeType ?? _imageMime(info.fileName);
      final (data, outMime) = await downscale(bytes, mime);
      return [
        {'type': 'image', 'data': base64Encode(data), 'mimeType': outMime},
      ];
    }
    const maxChars = 20000;
    final text = utf8.decode(bytes, allowMalformed: true);
    return [
      {
        'type': 'text',
        'text': '${info.fileName}:\n${text.length > maxChars ? '${text.substring(0, maxChars)}\n… (truncated, ${text.length} characters)' : text}',
      },
    ];
  }

  static String _imageMime(String name) => name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';

  Future<Project> _project(Map<String, dynamic> args) async {
    final id = _str(args, 'project_id');
    final list = await projects();
    return list.where((p) => p.id == id).firstOrNull ?? (throw AgentToolError('No project "$id". Call list_projects to see project ids.'));
  }

  static String _str(Map<String, dynamic> args, String key) {
    final v = args[key];
    if (v is! String || v.isEmpty) throw AgentToolError('"$key" is required.');
    return v;
  }

  static int _int(Object? v, int fallback) => v is num ? v.toInt() : fallback;

  static List<Object?> _list(Object? v, String key) => v is List ? v : throw AgentToolError('"$key" must be a list.');
}
