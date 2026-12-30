// lib/src/features/agent/application/agent_tool_handler.dart
//
// 에이전트(Claude·Cursor 등)가 브릿지로 부른 도구를 이 탭의 데이터로 처리합니다.
// 결과는 MCP CallToolResult 형태({content: [...], isError?})입니다.
//
// 에이전트가 저장한 라벨은 검수 표시를 "AI 제안"으로 남겨 사람이 확인하도록 합니다.
// 사람이 "확인"한 항목은 에이전트가 덮어쓰지 않습니다.
// 사람이 직접 만들었거나 고친 라벨은 overwrite: true일 때만 바꿉니다(수정 필요 표시가 있으면 그냥 고칠 수 있음).
// 사람이 고친 AI 초벌은 list_items(filter: "corrected")로 볼 수 있어, 에이전트가 다음 초벌에 참고합니다.
import 'dart:convert';
import 'dart:typed_data';

import '../../../core/models/data/data_info.dart';
import '../../../core/models/data/file_type.dart';
import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../../core/logic/cross_pairing.dart';
import '../../activity/activity.dart';
import '../../datasource/datasource.dart' show decodeText;
import '../../label/label.dart';
import '../../review/review.dart';
import '../../../core/codec/label_codec.dart';
import 'agent_insight_tools.dart';
import '../domain/how_to.dart';

export '../../../core/codec/label_codec.dart' show AgentToolError, agentLabelFormat, agentSupportsMode, LabelCodec;

typedef ReadBytes = Future<Uint8List> Function(DataInfo info);
typedef Downscale = Future<(Uint8List, String)> Function(Uint8List bytes, String mimeType);
typedef MarkReview = Future<void> Function(String projectId, Map<String, ReviewMark?> marks);

/// 공동 작업 검수 요약(공동 작업이 아니면 null). [progress]: 항목 id → 완료 여부.
typedef ReadCollab = CollabReview? Function(Project project, Map<String, bool> progress);

/// 이 기기에 남은 프로젝트 작업 이력(최신순)
typedef ReadActivity = Future<List<ActivityEvent>> Function(String projectId);

/// 사용법 글 묶음(assets/help/how_to.json)을 읽습니다.
typedef LoadHowTo = Future<HowToIndex> Function();

/// 제안 카드를 화면에 띄웁니다([AgentProposals]). id 하나를 받아 씁니다.
abstract class ProposalSink {
  int nextId();
  void add(Project project, AiAction action, String agentName);

  /// 제안의 지금 상태(없으면 null)
  AiActionState? stateOf(int id);
}

class AgentToolHandler {
  final Future<List<Project>> Function() projects;
  final LabelUseCases labels;
  final ReadBytes readBytes;
  final Downscale downscale;
  final MarkReview markReview;

  /// 라벨이 바뀐 프로젝트(진행률·검수 화면 새로 고침용)
  final void Function(String projectId) onLabelsChanged;

  final ReadCollab collab;
  final ReadActivity activity;
  final DateTime Function() now;
  final LoadHowTo howTo;
  final ProposalSink? proposals;

  /// 한 번에 저장할 수 있는 최대 라벨 수
  static const maxBatch = 200;

  AgentToolHandler({
    required this.projects,
    required this.labels,
    required this.readBytes,
    required this.downscale,
    required this.markReview,
    required this.onLabelsChanged,
    ReadCollab? collab,
    ReadActivity? activity,
    DateTime Function()? now,
    LoadHowTo? howTo,
    this.proposals,
  }) : howTo = howTo ?? _noHowTo,
       collab = collab ?? _noCollab,
       activity = activity ?? _noActivity,
       now = now ?? DateTime.now;

  static Future<HowToIndex> _noHowTo() async => HowToIndex(const []);
  static CollabReview? _noCollab(Project _, Map<String, bool> _) => null;
  static Future<List<ActivityEvent>> _noActivity(String _) async => const [];

  /// [agentName]은 AI 제안 표시에 남길 에이전트 이름.
  Future<Map<String, dynamic>> call(String tool, Map<String, dynamic> args, {String agentName = ''}) async {
    try {
      return switch (tool) {
        'list_projects' => _text(await _listProjects()),
        'get_project' => _text(await _getProject(args)),
        'list_items' => _text(await _listItems(args)),
        'project_status' => _text(await _projectStatus(args)),
        'get_quality' => _text(await _quality(args)),
        'recent_activity' => _text(await _recentActivity(args)),
        'how_to' => _text(await _howTo(args)),
        'get_item' => await _getItem(args),
        'set_label' => _text(await _setLabels(args, [args], agentName, overwrite: args['overwrite'] == true)),
        'set_labels' => _text(await _setLabels(args, _list(args['labels'], 'labels'), agentName, overwrite: args['overwrite'] == true)),
        'propose_action' => _text(await _propose(args, agentName)),
        'proposal_status' => _text(_proposalStatus(args)),
        _ => throw AgentToolError('Unknown tool: $tool'),
      };
    } on AgentToolError catch (e) {
      return error(e.message);
    } catch (e) {
      return error('zae-labeler failed: $e');
    }
  }

  /// 사용자가 앱에서 눌러야 실행되는 제안(검수 표시·항목 열기·기능 요청). 바로 바꾸지 않습니다.
  Future<Map<String, dynamic>> _propose(Map<String, dynamic> args, String agentName) async {
    final sink = proposals;
    if (sink == null) throw const AgentToolError('Proposals are not available in this app version.');
    if (args['kind'] == 'auto_label') throw const AgentToolError('auto_label is for the in-app assistant. Label the items yourself with set_labels.');
    final p = await _project(args);
    final stats = computeProjectStats(p, await labels.loadAll(p.id));
    final AiAction a;
    try {
      a = parseAiAction(sink.nextId(), args, p, stats, canAutoLabel: false);
    } on AiActionError catch (e) {
      throw AgentToolError(e.message);
    }
    sink.add(p, a, agentName);
    return {
      'proposal_id': a.id,
      'shown_to_user': true,
      'done': false,
      if (a.itemIds.isNotEmpty) 'items': a.itemIds.length,
      if (a.skipped > 0) 'skipped': a.skipped,
      'note': 'The user sees a card in zae-labeler and must press Run. Nothing has changed yet. Check with proposal_status.',
    };
  }

  Map<String, dynamic> _proposalStatus(Map<String, dynamic> args) {
    final sink = proposals;
    if (sink == null) throw const AgentToolError('Proposals are not available in this app version.');
    final ids = [
      for (final v in _list(args['proposal_ids'], 'proposal_ids'))
        if (v is num) v.toInt(),
    ];
    return {
      'proposals': [
        for (final id in ids)
          {
            'proposal_id': id,
            'state': switch (sink.stateOf(id)) {
              AiActionState.pending => 'waiting_for_user',
              AiActionState.done => 'done',
              AiActionState.dismissed => 'declined_by_user',
              AiActionState.failed => 'failed',
              null => 'unknown',
            },
          },
      ],
    };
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

  /// 사용법 검색: 질문과 가장 잘 맞는 사용법 단락(최대 5개)과 원문 주소.
  Future<Map<String, dynamic>> _howTo(Map<String, dynamic> args) async {
    final query = _str(args, 'query');
    final lang = (args['lang'] as String?)?.trim().toLowerCase() ?? 'en';
    final limit = _int(args['limit'], 3).clamp(1, 5);
    final index = await howTo();
    final hits = index.search(query, lang: lang.split(RegExp('[-_]')).first, limit: limit);
    return {
      'query': query,
      'results': [for (final d in hits) d.toJson()],
      if (hits.isEmpty)
        'note': 'No matching guide. The FAQ is at https://zae-labeler.web.app/faq/ . Answer only from what you know about this app, or say you are not sure.',
    };
  }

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
      if (stats.hasAiDrafts)
        'ai_drafts': {
          'confirmed_as_is': stats.aiAsIs,
          'confirmed_after_correction': stats.aiEdited,
          'corrected_by_person': stats.aiEditedAll,
          'waiting_for_review': stats.aiSuggested,
          if (stats.aiEditedAll > 0) 'tip': 'See what people corrected with list_items filter "corrected" before labeling more.',
        },
      if (p.mode == LabelingMode.crossClassification) 'note': 'Each item is a pair of files (item_id = pair id).',
    };
  }

  Future<Map<String, dynamic>> _listItems(Map<String, dynamic> args) async {
    final p = await _project(args);
    final all = await labels.loadAll(p.id);
    final byId = {for (final m in all) m.dataId: m};
    final stats = computeProjectStats(p, all);
    final filter = (args['filter'] as String?) ?? 'unlabeled';
    final cls = args['class'];
    if (cls != null && (cls is! String || !p.classes.contains(cls))) throw AgentToolError('Unknown class "$cls". Classes: ${p.classes.join(', ')}.');
    final disputes = filter == 'disputed' ? _collab(p, stats) : null;
    if (filter == 'disputed' && disputes == null) throw const AgentToolError('Disputes exist only in shared (team) projects.');
    final submitted = filter == 'submitted' ? _submissions(p, stats) : null;
    if (filter == 'submitted' && submitted == null) throw const AgentToolError('Submissions exist only in shared (team) projects.');
    final items = stats.items
        .where(
          (i) => switch (filter) {
            'all' => true,
            'unlabeled' => i.status == LabelStatus.incomplete,
            'labeled_with_problems' => i.status == LabelStatus.warning,
            'not_reviewed' => i.status != LabelStatus.incomplete && i.mark == null,
            'approved' => i.mark?.status == ReviewStatus.approved,
            'needs_fix' => i.mark?.status == ReviewStatus.needsFix,
            'ai_suggested' => i.mark?.status == ReviewStatus.aiSuggested,
            'corrected' => i.aiDraft?.edited ?? false,
            'disputed' => disputes!.openDisputes.contains(i.id),
            'submitted' => submitted!.waiting.contains(i.id),
            _ => throw AgentToolError(
              'Unknown filter "$filter". Use unlabeled, all, labeled_with_problems, not_reviewed, approved, needs_fix, ai_suggested, corrected, disputed or submitted.',
            ),
          },
        )
        .where((i) => cls == null || i.classes.contains(cls))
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
    // 한 항목만 보므로 그 라벨 하나만 읽습니다(전체 라벨·통계를 다시 계산하지 않음).
    final units = reviewUnitsOf(p);
    final index = units.indexWhere((u) => u.$1 == itemId);
    if (index < 0) throw AgentToolError('No item "$itemId" in this project.');
    final loaded = await labels.loadOrCreate(projectId: p.id, dataId: itemId, mode: p.mode);
    final current = loaded.isLabeled ? loaded : null;
    final item = reviewItemOf(p, index, itemId, units[index].$2, current);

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

  Future<Map<String, dynamic>> _setLabels(Map<String, dynamic> args, List<Object?> entries, String agentName, {bool overwrite = false}) async {
    final p = await _project(args);
    if (!agentSupportsMode(p.mode)) throw AgentToolError('${p.mode.name} projects cannot be labeled through the agent yet.');
    if (entries.isEmpty) throw const AgentToolError('No labels given.');
    if (entries.length > maxBatch) throw AgentToolError('At most $maxBatch labels per call.');

    final infos = {for (final d in p.dataInfos) d.id: d};
    final codec = LabelCodec(p);
    final existing = {for (final m in await labels.loadAll(p.id)) m.dataId: m};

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
        if (!overwrite && _personMade(p, itemId, existing[itemId])) {
          throw const AgentToolError(
            'A person made or corrected this label; it was not changed. Pass "overwrite": true only if the user asked you to replace labels people made.',
          );
        }
        final label = entry['label'];
        if (label is! Map) throw const AgentToolError('label must be an object.');
        String? text;
        final info = infos[itemId];
        if (p.mode == LabelingMode.textSpan && info != null) {
          try {
            text = decodeText(await readBytes(info));
          } catch (_) {
            text = null; // 내용을 못 읽으면 start/end만 받음
          }
        }
        final model = codec.build(itemId, Map<String, dynamic>.from(label), text: text);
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

  Future<Map<String, dynamic>> _projectStatus(Map<String, dynamic> args) async {
    final p = await _project(args);
    final stats = computeProjectStats(p, await labels.loadAll(p.id));
    final collab = _collab(p, stats);
    return projectStatusJson(p, stats, collab: collab, submissions: _submissionsOf(collab, stats), activity: await _activityOf(p.id), now: now());
  }

  Future<Map<String, dynamic>> _quality(Map<String, dynamic> args) async {
    final p = await _project(args);
    final stats = computeProjectStats(p, await labels.loadAll(p.id));
    return qualityJson(p, _collab(p, stats));
  }

  Future<Map<String, dynamic>> _recentActivity(Map<String, dynamic> args) async {
    final p = await _project(args);
    final days = _int(args['days'], 7).clamp(1, 31);
    final stats = computeProjectStats(p, await labels.loadAll(p.id));
    return recentActivityJson(p, await _activityOf(p.id), now: now(), days: days, collab: _collab(p, stats));
  }

  SubmissionStatus? _submissions(Project p, ProjectStats stats) => _submissionsOf(_collab(p, stats), stats);

  static SubmissionStatus? _submissionsOf(CollabReview? collab, ProjectStats stats) {
    if (collab == null) return null;
    final byId = {for (final i in stats.items) i.id: i};
    return SubmissionStatus.of(collab.submissions, {for (final i in stats.items) i.id: i.label}, (id) => byId[id]?.mark);
  }

  CollabReview? _collab(Project p, ProjectStats stats) => collab(p, {for (final i in stats.items) i.id: i.status == LabelStatus.complete});

  Future<List<ActivityEvent>> _activityOf(String projectId) async {
    try {
      return await activity(projectId);
    } catch (_) {
      return const []; // 이력을 못 읽어도 나머지는 답함
    }
  }

  // ── 도우미 ────────────────────────────────────────────────────────────────

  /// 사람이 만든(검수 표시 없이 라벨이 있음) 라벨이거나, 사람이 고친 AI 초벌인지. 수정 필요 표시가 있으면 고쳐도 됩니다.
  static bool _personMade(Project p, String itemId, LabelModel? label) {
    if (label == null || !label.isLabeled) return false;
    final mark = p.review[itemId];
    if (mark == null) return true;
    return mark.status == ReviewStatus.aiSuggested && mark.edited;
  }

  Map<String, dynamic> _itemJson(ReviewItem i, LabelModel? label) => {
    'item_id': i.id,
    'name': i.name,
    'status': switch (i.status) {
      LabelStatus.complete => 'labeled',
      LabelStatus.warning => 'labeled_with_problems',
      LabelStatus.incomplete => 'unlabeled',
    },
    if (LabelCodec.toAgent(label) case final l?) 'label': l,
    if (i.mark case final m?)
      'review': switch (m.status) {
        ReviewStatus.approved => 'approved',
        ReviewStatus.needsFix => 'needs_fix',
        ReviewStatus.aiSuggested => 'ai_suggested',
      },
    // 사람이 확인한 뒤 라벨이 바뀌어 다시 검수가 필요함(확인으로 치지 않음)
    if (i.changedSinceApproval) 'review': 'changed_after_approval',
    if (i.mark case ReviewMark(status: ReviewStatus.needsFix, :final note) when note.isNotEmpty) 'reviewer_note': note,
    if (i.aiDraft case final d?) 'ai_draft': {'by': d.by, 'corrected_by_person': d.edited, 'confirmed': !d.pending && i.mark?.status == ReviewStatus.approved},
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
    final text = decodeText(bytes);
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
