// test/features/agent/agent_bridge_test.dart
//
// 에이전트 연결: 도구 처리(라벨 형식·검증·AI 제안 표시)와 연결 컨트롤러(가짜 브릿지).
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';
import 'package:zae_labeler/src/features/label/application/label_di.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/agent/data/agent_bridge_transport.dart';
import 'package:zae_labeler/src/features/agent/domain/agent_install.dart';
import 'package:zae_labeler/src/features/agent/application/agent_tool_handler.dart';
import 'package:zae_labeler/src/features/agent/application/agent_bridge_provider.dart';
import 'package:zae_labeler/src/features/agent/application/agent_proposals.dart';
import 'package:zae_labeler/src/features/review/domain/ai_action.dart';
import 'package:zae_labeler/src/features/project/application/project_providers.dart';
import 'package:zae_labeler/src/features/review/domain/project_stats.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import '../../support/in_memory_storage_helper.dart';

final _t = DateTime(2026, 1, 1);

Project _project(LabelingMode mode, {ProjectReview review = ProjectReview.empty, int n = 3}) => Project(
  id: 'p',
  name: 'Pets',
  mode: mode,
  classes: const ['cat', 'dog'],
  dataInfos: [for (var i = 0; i < n; i++) DataInfo(id: 'd$i', fileName: 'img_$i.png')],
  review: review,
);

/// 가짜 브릿지: probe 결과와 이벤트를 테스트가 정합니다.
class FakeTransport implements AgentBridgeTransport {
  BridgeHello? hello;
  StreamController<BridgeEvent>? events;
  final responses = <String, Map<String, dynamic>>{};
  int probes = 0;

  @override
  bool get supported => true;

  @override
  Future<BridgeHello?> probe() async {
    probes++;
    return hello;
  }

  @override
  Stream<BridgeEvent> listen(int port) {
    events = StreamController<BridgeEvent>();
    return events!.stream;
  }

  @override
  Future<void> respond(int port, String id, Map<String, dynamic> result) async => responses[id] = result;

  @override
  Future<String?> localNetworkPermission() async => permission;
  String? permission;

  @override
  Future<Map<String, dynamic>?> setupOtherApps(int port) async => null;

  @override
  Future<Map<String, dynamic>?> removeFromApps(int port) async => null;

  @override
  void close() {
    final e = events;
    events = null;
    if (e != null && !e.isClosed) e.close();
  }

  @override
  String assetUrl(String path) => 'https://example.test/$path';

  @override
  Future<(Uint8List, String)> downscaleImage(Uint8List bytes, String mimeType, {int maxSide = 1568}) async => (bytes, 'image/jpeg');
}

Map<String, dynamic> _json(Map<String, dynamic> result) => jsonDecode((result['content'] as List).first['text'] as String) as Map<String, dynamic>;

void main() {
  late InMemoryStorageHelper storage;
  late ProviderContainer c;
  late FakeTransport transport;

  Future<void> setUpContainer(Project project, {List<LabelModel> labels = const [], Map<String, Object> prefs = const {}}) async {
    SharedPreferences.setMockInitialValues(prefs);
    final sp = await SharedPreferences.getInstance();
    storage = InMemoryStorageHelper()
      ..projects = [project]
      ..seed('p', labels);
    transport = FakeTransport();
    c = ProviderContainer(
      overrides: [
        storageHelperProvider.overrideWithValue(storage),
        localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
        sharedPreferencesProvider.overrideWithValue(sp),
        agentBridgeTransportProvider.overrideWithValue(transport),
      ],
    );
    addTearDown(c.dispose);
    await c.read(projectListProvider.future);
  }

  AgentToolHandler handler({Future<Uint8List> Function(DataInfo)? readBytes}) {
    final base = c.read(agentToolHandlerProvider);
    return AgentToolHandler(
      projects: base.projects,
      labels: base.labels,
      readBytes: readBytes ?? (_) async => Uint8List.fromList([1, 2, 3]),
      downscale: base.downscale,
      markReview: base.markReview,
      onLabelsChanged: base.onLabelsChanged,
    );
  }

  group('도구', () {
    test('list_projects / get_project / list_items', () async {
      await setUpContainer(
        _project(LabelingMode.singleClassification),
        labels: [SingleClassificationLabelModel(dataId: 'd0', label: 'cat', labeledAt: _t)],
      );
      final h = handler();
      final projects = jsonDecode((await h.call('list_projects', {}))['content'][0]['text'] as String) as List;
      expect(projects.single['project_id'], 'p');
      expect(projects.single['unlabeled'], 2);

      final p = _json(await h.call('get_project', {'project_id': 'p'}));
      expect(p['label_format'], contains('"class"'));
      expect(p['classes'], ['cat', 'dog']);

      final items = _json(await h.call('list_items', {'project_id': 'p'}));
      expect(items['total'], 2);
      expect([for (final i in items['items'] as List) i['item_id']], ['d1', 'd2']);

      final all = _json(await h.call('list_items', {'project_id': 'p', 'filter': 'all', 'limit': 1}));
      expect(all['items'][0]['label'], {'class': 'cat'});
      expect(all['next_offset'], 1);
    });

    test('get_item은 설명과 이미지를 돌려준다', () async {
      await setUpContainer(_project(LabelingMode.singleClassification));
      final r = await handler().call('get_item', {'project_id': 'p', 'item_id': 'd1'});
      final content = r['content'] as List;
      expect(jsonDecode(content[0]['text'] as String)['name'], 'img_1.png');
      expect(content[1], {
        'type': 'image',
        'data': base64Encode([1, 2, 3]),
        'mimeType': 'image/jpeg',
      });
    });

    test('get_item은 그 라벨 하나만 읽는다(전체 라벨을 다시 읽지 않음)', () async {
      await setUpContainer(
        _project(LabelingMode.singleClassification),
        labels: [SingleClassificationLabelModel(dataId: 'd0', label: 'cat', labeledAt: _t)],
      );
      final before = storage.loadAllCalls;
      final labeled = jsonDecode(((await handler().call('get_item', {'project_id': 'p', 'item_id': 'd0'}))['content'] as List)[0]['text'] as String);
      expect(labeled['label'], {'class': 'cat'});
      expect(labeled['status'], 'labeled');
      final empty = jsonDecode(((await handler().call('get_item', {'project_id': 'p', 'item_id': 'd1'}))['content'] as List)[0]['text'] as String);
      expect(empty.containsKey('label'), isFalse);
      expect(empty['status'], 'unlabeled');
      expect(storage.loadAllCalls, before);
      expect((await handler().call('get_item', {'project_id': 'p', 'item_id': 'nope'}))['isError'], isTrue);
    });

    test('검수 표시만 바꾸면 진행률을 다시 계산하지 않는다', () async {
      await setUpContainer(
        _project(LabelingMode.singleClassification),
        labels: [SingleClassificationLabelModel(dataId: 'd0', label: 'cat', labeledAt: _t)],
      );
      final sub = c.listen(projectSummaryProvider('p'), (_, _) {});
      addTearDown(sub.close);
      await c.read(projectSummaryProvider('p').future);
      final before = storage.loadAllCalls;
      await c.read(projectListProvider.notifier).setReviewMark('p', 'd0', const ReviewMark.approved());
      await c.read(projectSummaryProvider('p').future);
      expect(storage.loadAllCalls, before);
      expect(c.read(projectListProvider).value!.single.review['d0']?.status, ReviewStatus.approved);
      expect(c.read(projectListProvider).value!.single.review['d0']!.fingerprint, isNotEmpty, reason: '지문을 기기 라벨로 채움');
      // 확인 수는 라벨을 다시 읽지 않고 반영
      expect(c.read(projectProgressProvider('p')).value!.approved, 1);
    });

    test('예전 확인(지문 없음)은 한 번 채우고, 다시 부르면 아무것도 하지 않음', () async {
      await setUpContainer(
        _project(LabelingMode.singleClassification).copyWith(review: ProjectReview.empty.set('d0', const ReviewMark.approved())),
        labels: [SingleClassificationLabelModel(dataId: 'd0', label: 'cat', labeledAt: _t)],
      );
      await c.read(projectListProvider.future);
      final notifier = c.read(projectListProvider.notifier);
      expect(await notifier.fillApprovalFingerprints('p'), 1);
      expect(c.read(projectListProvider).value!.single.review['d0']!.fingerprint, isNotEmpty);
      expect(await notifier.fillApprovalFingerprints('p'), 0);
    });

    test('set_label은 저장하고 AI 제안으로 표시한다', () async {
      await setUpContainer(_project(LabelingMode.singleClassification));
      final r = await handler().call('set_label', {
        'project_id': 'p',
        'item_id': 'd1',
        'label': {'class': 'dog'},
      }, agentName: 'claude-ai');
      expect(r['isError'], isNull);
      final saved = await c.read(labelUseCasesProvider).loadAll('p');
      expect((saved.single as SingleClassificationLabelModel).label, 'dog');
      final review = c.read(projectListProvider).value!.single.review;
      expect(review['d1'], const ReviewMark(ReviewStatus.aiSuggested, 'claude-ai'));
      // 저장소에도 남는다
      expect((await storage.loadProjectList()).single.review['d1']?.status, ReviewStatus.aiSuggested);
    });

    test('잘못된 클래스·없는 항목·확인된 항목은 거절한다', () async {
      await setUpContainer(_project(LabelingMode.singleClassification, review: ProjectReview.empty.set('d0', const ReviewMark.approved())));
      final h = handler();
      final bad = await h.call('set_label', {
        'project_id': 'p',
        'item_id': 'd1',
        'label': {'class': 'bird'},
      });
      expect(bad['isError'], isTrue);
      expect(bad['content'][0]['text'], contains('cat, dog'));

      final missing = await h.call('set_label', {
        'project_id': 'p',
        'item_id': 'nope',
        'label': {'class': 'cat'},
      });
      expect(missing['isError'], isTrue);

      final approved = await h.call('set_label', {
        'project_id': 'p',
        'item_id': 'd0',
        'label': {'class': 'cat'},
      });
      expect(approved['isError'], isTrue);
      expect(await c.read(labelUseCasesProvider).loadAll('p'), isEmpty);
    });

    test('사람이 만들었거나 고친 라벨은 overwrite 없이는 바꾸지 않고, 고친 초벌은 corrected로 보인다', () async {
      final review = ProjectReview.empty
          .set('d1', const ReviewMark(ReviewStatus.aiSuggested, 'claude', true))
          .set('d2', const ReviewMark(ReviewStatus.needsFix, 'wrong class'));
      await setUpContainer(
        _project(LabelingMode.singleClassification, review: review),
        labels: [
          for (final id in ['d0', 'd1', 'd2']) SingleClassificationLabelModel(dataId: id, label: 'cat', labeledAt: _t),
        ],
      );
      final h = handler();
      Future<Map<String, dynamic>> set(String id, {bool overwrite = false}) => h.call('set_label', {
        'project_id': 'p',
        'item_id': id,
        'label': {'class': 'dog'},
        if (overwrite) 'overwrite': true,
      });

      final human = await set('d0');
      expect(human['isError'], isTrue);
      expect(human['content'][0]['text'], contains('overwrite'));
      expect((await set('d1'))['isError'], isTrue, reason: '사람이 고친 AI 초벌');
      expect((await set('d2'))['isError'], isNull, reason: '수정 필요는 고칠 수 있음');
      expect((await set('d0', overwrite: true))['isError'], isNull);

      final corrected = _json(await h.call('list_items', {'project_id': 'p', 'filter': 'corrected'}));
      expect([for (final i in corrected['items'] as List) i['item_id']], ['d1']);
      expect(corrected['items'][0]['ai_draft'], {'by': 'claude', 'corrected_by_person': true, 'confirmed': false});
      final info = _json(await h.call('get_project', {'project_id': 'p'}));
      expect(info['ai_drafts']['corrected_by_person'], 1);
    });

    test('AI 초벌 기록: 확인해도 남아 정확도(그대로 / 고친 뒤)를 셀 수 있다', () {
      var r = ProjectReview.empty
          .set('a', const ReviewMark(ReviewStatus.aiSuggested, 'claude'))
          .set('b', const ReviewMark(ReviewStatus.aiSuggested, 'claude', true))
          .set('c', const ReviewMark(ReviewStatus.aiSuggested, 'claude'));
      r = r.set('a', const ReviewMark.approved()).set('b', const ReviewMark.approved());
      expect(r.aiConfirmed, (asIs: 1, edited: 1));
      expect(r.aiDraftOf('b'), const AiDraft('claude', edited: true));
      expect(r.aiDraftOf('c'), const AiDraft('claude', pending: true));
      final back = ProjectReview.fromJson(jsonDecode(jsonEncode(r.toJson())));
      expect(back.aiConfirmed, (asIs: 1, edited: 1));
      expect(back.aiDraftOf('c')?.pending, isTrue);
      // 다시 AI가 초벌하면 예전 기록 대신 새 초벌
      expect(r.set('a', const ReviewMark(ReviewStatus.aiSuggested, 'cursor')).aiDraftOf('a'), const AiDraft('cursor', pending: true));
    });

    test('set_labels: 일부만 실패하면 나머지는 저장한다', () async {
      await setUpContainer(_project(LabelingMode.multiClassification));
      final r = _json(
        await handler().call('set_labels', {
          'project_id': 'p',
          'labels': [
            {
              'item_id': 'd0',
              'label': {
                'classes': ['cat', 'dog'],
              },
            },
            {
              'item_id': 'd1',
              'label': {'classes': []},
            },
          ],
        }),
      );
      expect(r['saved'], 1);
      expect((r['failed'] as List).single['item_id'], 'd1');
      final saved = await c.read(labelUseCasesProvider).loadAll('p');
      expect((saved.single as MultiClassificationLabelModel).label, {'cat', 'dog'});
    });

    test('바운딩 박스: 0~1 비율 좌표로 저장하고, 밖으로 나가면 거절한다', () async {
      await setUpContainer(_project(LabelingMode.boundingBox));
      final h = handler();
      final ok = await h.call('set_label', {
        'project_id': 'p',
        'item_id': 'd0',
        'label': {
          'boxes': [
            {'class': 'cat', 'x': 0.1, 'y': 0.2, 'w': 0.3, 'h': 0.4},
          ],
        },
      });
      expect(ok['isError'], isNull);
      final box = ((await c.read(labelUseCasesProvider).loadAll('p')).single as BoundingBoxLabelModel).boxes.single;
      expect([box.classLabel, box.x, box.y, box.w, box.h], ['cat', 0.1, 0.2, 0.3, 0.4]);

      final out = await h.call('set_label', {
        'project_id': 'p',
        'item_id': 'd1',
        'label': {
          'boxes': [
            {'class': 'cat', 'x': 0.8, 'y': 0.2, 'w': 0.5, 'h': 0.4},
          ],
        },
      });
      expect(out['isError'], isTrue);
    });

    test('교차 분류: 쌍 id로 relation을 저장하고 get_item은 두 파일을 준다', () async {
      await setUpContainer(_project(LabelingMode.crossClassification));
      final h = handler();
      final items = _json(await h.call('list_items', {'project_id': 'p'}));
      expect(items['total'], 3);
      final pairId = items['items'][0]['item_id'] as String;
      expect(pairId, CrossDataPair.idFor('d0', 'd1'));

      final item = await h.call('get_item', {'project_id': 'p', 'item_id': pairId});
      expect((item['content'] as List).where((e) => e['type'] == 'image'), hasLength(2));

      await h.call('set_label', {
        'project_id': 'p',
        'item_id': pairId,
        'label': {'relation': 'cat'},
      });
      final saved = (await c.read(labelUseCasesProvider).loadAll('p')).single as CrossClassificationLabelModel;
      expect([saved.label?.sourceId, saved.label?.targetId, saved.label?.relation], ['d0', 'd1', 'cat']);
    });

    test('세그멘테이션은 아직 지원하지 않는다', () async {
      await setUpContainer(_project(LabelingMode.singleClassSegmentation));
      final r = await handler().call('set_label', {
        'project_id': 'p',
        'item_id': 'd0',
        'label': {'class': 'cat'},
      });
      expect(r['isError'], isTrue);
    });
  });

  group('제안 후 확인(propose_action)', () {
    test('카드만 만들고, 사용자가 실행해야 검수 표시를 저장한다', () async {
      await setUpContainer(
        _project(LabelingMode.singleClassification),
        labels: [SingleClassificationLabelModel(dataId: 'd0', label: 'cat', labeledAt: _t)],
      );
      final h = c.read(agentToolHandlerProvider);
      final r = _json(
        await h.call('propose_action', {
          'project_id': 'p',
          'kind': 'approve',
          'item_ids': ['d0', 'd1', 'zz'],
          'reason': 'Looks right',
        }, agentName: 'Claude'),
      );
      expect(r['done'], isFalse);
      expect(r['items'], 1);
      expect(r['skipped'], 2, reason: '라벨 없는 d1, 없는 zz');
      final id = r['proposal_id'] as int;

      final list = c.read(agentProposalsProvider);
      expect(list.single.agent, 'Claude');
      expect(list.single.projectName, 'Pets');
      expect((await c.read(projectListProvider.future)).single.review['d0'], isNull, reason: '확인 전에는 그대로');
      expect(
        _json(
          await h.call('proposal_status', {
            'proposal_ids': [id, 999],
          }),
        )['proposals'],
        [
          {'proposal_id': id, 'state': 'waiting_for_user'},
          {'proposal_id': 999, 'state': 'unknown'},
        ],
      );

      expect(await c.read(agentProposalsProvider.notifier).confirm(id), isTrue);
      expect((await c.read(projectListProvider.future)).single.review['d0']?.status, ReviewStatus.approved);
      expect(
        _json(
          await h.call('proposal_status', {
            'proposal_ids': [id],
          }),
        )['proposals'][0]['state'],
        'done',
      );
    });

    test('자동 라벨링·잘못된 제안은 오류, 안 함은 declined', () async {
      await setUpContainer(_project(LabelingMode.singleClassification));
      final h = c.read(agentToolHandlerProvider);
      expect((await h.call('propose_action', {'project_id': 'p', 'kind': 'auto_label', 'reason': 'x'}))['isError'], isTrue);
      expect(
        (await h.call('propose_action', {
          'project_id': 'p',
          'kind': 'needs_fix',
          'item_ids': ['d0'],
          'reason': 'x',
        }))['isError'],
        isTrue,
      );
      final r = _json(await h.call('propose_action', {'project_id': 'p', 'kind': 'request_feature', 'note': 'Add VOC export', 'reason': 'x'}));
      c.read(agentProposalsProvider.notifier).dismiss(r['proposal_id'] as int);
      expect(
        _json(
          await h.call('proposal_status', {
            'proposal_ids': [r['proposal_id']],
          }),
        )['proposals'][0]['state'],
        'declined_by_user',
      );
      expect(c.read(agentProposalsProvider).single.action.kind, AiActionKind.requestFeature);
    });
  });

  group('AI 제안 검수', () {
    test('저장 형식과 통계', () {
      final review = ProjectReview.empty.set('d0', const ReviewMark(ReviewStatus.aiSuggested, 'cursor')).set('d1', const ReviewMark.approved());
      expect(review.toJson(), {
        'approved': ['d1'],
        'ai_suggested': {'d0': 'cursor'},
      });
      expect(ProjectReview.fromJson(review.toJson())['d0'], const ReviewMark(ReviewStatus.aiSuggested, 'cursor'));
      final edited = review.set('d0', const ReviewMark(ReviewStatus.aiSuggested, 'cursor').asEdited());
      expect(edited.toJson()['ai_edited'], ['d0']);
      expect(ProjectReview.fromJson(edited.toJson())['d0'], const ReviewMark(ReviewStatus.aiSuggested, 'cursor', true));

      final p = _project(LabelingMode.singleClassification, review: review);
      final stats = computeProjectStats(p, [
        SingleClassificationLabelModel(dataId: 'd0', label: 'cat', labeledAt: _t),
        SingleClassificationLabelModel(dataId: 'd1', label: 'dog', labeledAt: _t),
      ]);
      expect(stats.aiSuggested, 1);
      // 미검수는 라벨이 있는 것만(라벨 없는 d2는 검수할 것이 없음)
      expect(stats.unreviewed, 0);
      // AI 제안은 아직 사람이 확인하지 않은 라벨
      expect(stats.labeledUnreviewed, 1);
      expect(filterReviewItems(stats.items, review: ReviewFilter.aiSuggested).single.id, 'd0');
    });
  });

  group('연결 컨트롤러', () {
    setUp(() => AgentBridgeController.retryInterval = const Duration(milliseconds: 10));

    test('켜면 브릿지를 찾아 붙고, 도구 호출에 답한다', () async {
      await setUpContainer(_project(LabelingMode.singleClassification));
      expect(c.read(agentBridgeProvider).status, AgentBridgeStatus.off);

      await c.read(agentBridgeProvider.notifier).setEnabled(true);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(c.read(agentBridgeProvider).status, AgentBridgeStatus.searching);
      expect(transport.probes, greaterThan(1));

      transport.hello = const BridgeHello(port: 47821, version: '1.0.0', client: 'claude-ai');
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(c.read(agentBridgeProvider).status, AgentBridgeStatus.connected);
      expect(c.read(agentBridgeProvider).client, 'claude-ai');

      transport.events!.add(const BridgeCall(id: '1', tool: 'list_projects', args: {}, client: 'claude-ai'));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(transport.responses['1']?['isError'], isNull);
      expect(c.read(agentBridgeProvider).activity.single.tool, 'list_projects');

      // 다른 탭이 가져가면 다시 붙지 않는다
      transport.events!.add(const BridgeReplaced());
      transport.close();
      final probes = transport.probes;
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(c.read(agentBridgeProvider).status, AgentBridgeStatus.replaced);
      expect(transport.probes, probes);

      // 이 탭으로 다시 가져오기
      c.read(agentBridgeProvider.notifier).reconnect();
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(c.read(agentBridgeProvider).status, AgentBridgeStatus.connected);

      // 브릿지가 꺼지면 다시 찾는다
      transport.hello = null;
      transport.close();
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(c.read(agentBridgeProvider).status, AgentBridgeStatus.searching);

      await c.read(agentBridgeProvider.notifier).setEnabled(false);
      expect(c.read(agentBridgeProvider).status, AgentBridgeStatus.off);
      expect(c.read(sharedPreferencesProvider).getBool(AgentBridgeController.prefKey), isFalse);
    });

    test('켜 둔 설정은 다음에 열 때 바로 연결을 시작한다', () async {
      await setUpContainer(_project(LabelingMode.singleClassification), prefs: {AgentBridgeController.prefKey: true});
      transport.hello = const BridgeHello(port: 47821, version: '1.0.0', client: 'cursor');
      expect(c.read(agentBridgeProvider).status, AgentBridgeStatus.searching);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(c.read(agentBridgeProvider).status, AgentBridgeStatus.connected);
    });
  });

  test('설치 명령과 딥링크', () {
    final i = AgentInstall.fromAssetUrl((p) => 'https://zae-labeler.web.app/$p');
    expect(i.claudeCodeCommand, 'claude mcp add --transport stdio zae-labeler -- npx -y https://zae-labeler.web.app/agent/zae-labeler-agent.tgz');
    expect(i.claudeCodeSkillCommand, 'npx -y https://zae-labeler.web.app/agent/zae-labeler-agent.tgz --install-skill');
    final cfg = jsonDecode(i.jsonConfig)['mcpServers']['zae-labeler'];
    expect(cfg, {
      'command': 'npx',
      'args': ['-y', 'https://zae-labeler.web.app/agent/zae-labeler-agent.tgz'],
    });
    final cursor = i.cursorDeepLink;
    expect(cursor.scheme, 'cursor');
    expect(jsonDecode(utf8.decode(base64Decode(cursor.queryParameters['config']!))), cfg);
    expect(jsonDecode(Uri.decodeComponent(i.vscodeDeepLink.query))['name'], 'zae-labeler');
  });
}
