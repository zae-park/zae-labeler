// test/features/agent/agent_insight_tools_test.dart
//
// 에이전트 질문 도구: project_status · get_quality · recent_activity · list_items 필터 확장.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/core/models/label/label_fingerprint.dart';
import 'package:zae_labeler/src/features/cloud/cloud.dart' show ProjectSubmissions;
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/activity/activity.dart';
import 'package:zae_labeler/src/features/agent/application/agent_bridge_provider.dart';
import 'package:zae_labeler/src/features/agent/application/agent_insight_tools.dart';
import 'package:zae_labeler/src/features/agent/application/agent_tool_handler.dart';
import 'package:zae_labeler/src/features/project/application/project_providers.dart';
import 'package:zae_labeler/src/features/review/review.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';

import '../../support/in_memory_storage_helper.dart';

final _t = DateTime(2026, 1, 1);
final _now = DateTime.utc(2026, 3, 10, 12);

SingleClassificationLabelModel _l(String id, String c) => SingleClassificationLabelModel(dataId: id, label: c, labeledAt: _t);

/// d0~d5: cat 4개, dog 1개(d4), 라벨 없음 1개(d5). mouse는 아무도 안 씀.
Project _project({ProjectReview review = ProjectReview.empty}) => Project(
  id: 'p',
  name: 'Pets',
  mode: LabelingMode.singleClassification,
  classes: const ['cat', 'dog', 'mouse'],
  dataInfos: [for (var i = 0; i < 6; i++) DataInfo(id: 'd$i', fileName: 'img_$i.png')],
  review: review,
);

final _labels = [_l('d0', 'cat'), _l('d1', 'cat'), _l('d2', 'cat'), _l('d3', 'cat'), _l('d4', 'dog')];

final _review = ProjectReview({
  'd0': const ReviewMark(ReviewStatus.approved),
  'd1': const ReviewMark(ReviewStatus.needsFix, 'not a cat'),
  'd2': const ReviewMark(ReviewStatus.aiSuggested, 'Claude'),
});

Map<String, dynamic> _json(Map<String, dynamic> result) {
  expect(result['isError'], isNot(true), reason: '$result');
  return jsonDecode((result['content'] as List).first['text'] as String) as Map<String, dynamic>;
}

ActivityEvent _event(String id, DateTime at, ActivityType type, {int count = 1, ActivityActor actor = ActivityActor.local}) =>
    ActivityEvent(id: id, at: at, actor: actor, type: type, count: count, itemName: 'img_$id.png');

void main() {
  late ProviderContainer c;

  Future<void> setUpContainer(Project project) async {
    SharedPreferences.setMockInitialValues(const {});
    final sp = await SharedPreferences.getInstance();
    final storage = InMemoryStorageHelper()
      ..projects = [project]
      ..seed('p', _labels);
    c = ProviderContainer(
      overrides: [
        storageHelperProvider.overrideWithValue(storage),
        localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
        sharedPreferencesProvider.overrideWithValue(sp),
      ],
    );
    addTearDown(c.dispose);
    await c.read(projectListProvider.future);
  }

  AgentToolHandler handler({ReadCollab? collab, ReadActivity? activity}) {
    final base = c.read(agentToolHandlerProvider);
    return AgentToolHandler(
      projects: base.projects,
      labels: base.labels,
      readBytes: (_) async => Uint8List(0),
      downscale: base.downscale,
      markReview: base.markReview,
      onLabelsChanged: base.onLabelsChanged,
      collab: collab,
      activity: activity,
      now: () => _now,
    );
  }

  test('project_status: 진행·검수·클래스 분포·다음 할 일', () async {
    await setUpContainer(_project(review: _review));
    final s = _json(await handler().call('project_status', {'project_id': 'p'}));
    expect(s['items'], 6);
    expect(s['progress'], {'labeled': 5, 'labeled_with_problems': 0, 'unlabeled': 1, 'percent_done': 83});
    expect(s['review'], {'approved': 1, 'needs_fix': 1, 'ai_suggested': 1, 'not_reviewed': 2});
    expect(s['classes'], [
      {'class': 'cat', 'items': 4},
      {'class': 'dog', 'items': 1},
      {'class': 'mouse', 'items': 0},
    ]);
    expect(s['unused_classes'], ['mouse']);
    expect(s.containsKey('rare_classes'), isFalse); // dog 1개는 cat 4개의 1/4 이상
    final steps = (s['next_steps'] as List).join('\n');
    expect(steps, contains('1 items were sent back'));
    expect(steps, contains('1 AI suggestions'));
    expect(steps, contains('1 items are still unlabeled'));
    expect(steps, contains('label_project'));
    expect(steps, contains('mouse'));
    expect(steps, contains('2 labeled items have not been reviewed'));
    expect(s.containsKey('team'), isFalse);
    expect(s['activity'], {'changes_last_7_days': 0});
  });

  test('가장 많은 클래스의 1/4보다 적은 클래스는 rare_classes', () {
    final p = Project(
      id: 'p',
      name: 'Pets',
      mode: LabelingMode.singleClassification,
      classes: const ['cat', 'dog'],
      dataInfos: [for (var i = 0; i < 10; i++) DataInfo(id: 'd$i', fileName: '$i.png')],
    );
    final stats = computeProjectStats(p, [for (var i = 0; i < 9; i++) _l('d$i', 'cat'), _l('d9', 'dog')]);
    final s = projectStatusJson(p, stats, now: _now);
    expect(s['rare_classes'], ['dog']);
    expect((s['next_steps'] as List).join(), contains('far fewer items'));
  });

  test('project_status: 이력과 공동 작업 요약을 함께 보여 준다', () async {
    await setUpContainer(_project());
    final events = [
      _event('a', _now.subtract(const Duration(days: 1)), ActivityType.labeled, count: 3),
      _event('b', _now.subtract(const Duration(days: 2)), ActivityType.agentLabeled, count: 2, actor: ActivityActor.agent),
      _event('c', _now.subtract(const Duration(days: 20)), ActivityType.labeled, count: 9),
    ];
    final s = _json(
      await handler(
        collab: (p, progress) => const CollabReview(openDisputes: {'d3'}, resolvedDisputes: {'d0', 'd1'}, names: {'u1': 'A', 'u2': 'B'}),
        activity: (_) async => events,
      ).call('project_status', {'project_id': 'p'}),
    );
    expect(s['team'], containsPair('open_disputes', 1));
    expect(s['team'], containsPair('resolved_disputes', 2));
    expect(s['team'], containsPair('members', 2));
    expect(s['activity']['changes_last_7_days'], 5);
    expect(s['activity']['by_last_7_days'], {'this device': 3, 'AI agent': 2});
    expect(s['activity']['last_change'], _now.subtract(const Duration(days: 1)).toIso8601String());
    expect((s['next_steps'] as List).join('\n'), contains('1 items have conflicting labels'));
  });

  test('모두 끝난 프로젝트는 내보내기를 권한다', () async {
    final p = Project(
      id: 'p',
      name: 'Pets',
      mode: LabelingMode.singleClassification,
      classes: const ['cat'],
      dataInfos: const [DataInfo(id: 'd0', fileName: 'a.png')],
      review: const ProjectReview({'d0': ReviewMark(ReviewStatus.approved)}),
    );
    final stats = computeProjectStats(p, [_l('d0', 'cat')]);
    final s = projectStatusJson(p, stats, now: _now);
    expect(s['next_steps'], ['Everything is labeled and reviewed. The project is ready to export.']);
  });

  test('list_items: 새 필터와 class', () async {
    await setUpContainer(_project(review: _review));
    final h = handler(collab: (p, progress) => const CollabReview(openDisputes: {'d3', 'd4'}));
    Future<List<String>> ids(Map<String, dynamic> args) async => [
      for (final i in _json(await h.call('list_items', {'project_id': 'p', ...args}))['items'] as List) i['item_id'] as String,
    ];
    expect(await ids({'filter': 'not_reviewed'}), ['d3', 'd4']);
    expect(await ids({'filter': 'approved'}), ['d0']);
    expect(await ids({'filter': 'all', 'class': 'dog'}), ['d4']);
    expect(await ids({'filter': 'all', 'class': 'cat'}), ['d0', 'd1', 'd2', 'd3']);
    expect(await ids({'filter': 'disputed'}), ['d3', 'd4']);
    expect(await ids({'filter': 'disputed', 'class': 'cat'}), ['d3']);
    expect(await ids({'filter': 'labeled_with_problems'}), isEmpty);

    final unknown = await h.call('list_items', {'project_id': 'p', 'filter': 'all', 'class': 'horse'});
    expect(unknown['isError'], isTrue);
    expect(unknown['content'][0]['text'], contains('cat, dog, mouse'));
  });

  test('제출 현황: 낸 그대로인 것만 세고, 확인 안 된 것은 filter "submitted"로', () async {
    await setUpContainer(_project(review: _review));
    final subs = ProjectSubmissions({
      'u1': {'d0': labelFingerprint(_l('d0', 'cat'))}, // 냈고 확인됨
      'u2': {
        'd3': labelFingerprint(_l('d3', 'cat')), // 냈고 아직 확인 안 됨
        'd4': labelFingerprint(_l('d4', 'cat')), // 낸 뒤 dog로 바뀜 → 제출 아님
      },
    });
    final h = handler(
      collab: (p, progress) => CollabReview(names: const {'u1': 'Lee', 'u2': 'Kim'}, me: 'u1', submissions: subs),
    );
    final items = _json(await h.call('list_items', {'project_id': 'p', 'filter': 'submitted'}))['items'] as List;
    expect([for (final i in items) i['item_id']], ['d3']);

    final status = _json(await h.call('project_status', {'project_id': 'p'}));
    expect(status['team']['submissions'], {
      'submitted': 2,
      'waiting_for_review': 1,
      'by_member': {'you': 1, 'Kim': 1},
      'note': 'A label counts as submitted only while it is unchanged since submission; edited labels must be submitted again.',
    });
    expect(status['next_steps'], contains(contains('filter "submitted"')));

    // 혼자 쓰는 프로젝트에는 제출이 없음
    final solo = await handler().call('list_items', {'project_id': 'p', 'filter': 'submitted'});
    expect(solo['isError'], isTrue);
  });

  test('SubmissionStatus: 낸 뒤 바뀐 라벨과 목록에 없는 항목은 빠진다', () {
    final subs = ProjectSubmissions({
      'a': {'x': labelFingerprint(_l('x', 'cat')), 'gone': 'zzz'},
      'b': {'y': labelFingerprint(_l('y', 'cat'))},
    });
    final s = SubmissionStatus.of(subs, {'x': _l('x', 'cat'), 'y': _l('y', 'dog')}, (id) => id == 'x' ? const ReviewMark.approved() : null);
    expect(s.submitted, {'x': 'a'});
    expect(s.waiting, isEmpty);
    expect(s.byUser, {'a': 1});
    expect(SubmissionStatus.of(ProjectSubmissions.empty, const {}, (_) => null).submitted, isEmpty);
  });

  test('혼자 쓰는 프로젝트: disputed 필터는 안내 오류, get_quality는 안내', () async {
    await setUpContainer(_project());
    final h = handler();
    final r = await h.call('list_items', {'project_id': 'p', 'filter': 'disputed'});
    expect(r['isError'], isTrue);
    expect(r['content'][0]['text'], contains('shared'));
    final q = _json(await h.call('get_quality', {'project_id': 'p'}));
    expect(q['team_project'], isFalse);
  });

  test('get_quality: 멤버 이름·비율·kappa 뜻', () async {
    await setUpContainer(_project());
    const report = QualityReport(
      members: [
        MemberQuality(uid: 'u1', labels: 10, approved: 6, needsFix: 2, reviewsGiven: 3, conflicts: 2, meanAgreement: 0.5),
        MemberQuality(uid: 'u2', labels: 4, assigned: 5, assignedDone: 4),
      ],
      conflictAgreement: 0.5,
      conflictCount: 2,
      checkCount: 8,
      checkAgreement: 0.875,
      kappa: 0.7123,
    );
    final q = _json(
      await handler(
        collab: (p, progress) => const CollabReview(quality: report, names: {'u2': 'Kim'}, me: 'u1'),
      ).call('get_quality', {'project_id': 'p'}),
    );
    final members = q['members'] as List;
    expect(members[0]['name'], 'me');
    expect(members[0]['approval_rate'], '75%');
    expect(members[0]['agreement_in_disputes'], 0.5);
    expect(members[1]['name'], 'Kim');
    expect(members[1]['assigned_done'], 4);
    expect(members[1].containsKey('approval_rate'), isFalse);
    expect(q['double_labeling'], {'samples': 8, 'mean_agreement': 0.875, 'cohen_kappa': 0.712, 'kappa_meaning': 'substantial'});
    expect(q['how_to_read'], contains('kappa'));

    final empty = _json(await handler(collab: (p, progress) => const CollabReview()).call('get_quality', {'project_id': 'p'}));
    expect(empty['note'], contains('No labels or reviews'));
  });

  test('recent_activity: 기간·날짜·사람·종류별 합계', () async {
    await setUpContainer(_project());
    final events = [
      _event('a', _now.subtract(const Duration(hours: 1)), ActivityType.labeled, count: 3),
      _event('b', _now.subtract(const Duration(days: 2)), ActivityType.reviewApproved),
      _event('c', _now.subtract(const Duration(days: 10)), ActivityType.agentLabeled, count: 4, actor: ActivityActor.agent),
    ];
    final h = handler(activity: (_) async => events);
    final week = _json(await h.call('recent_activity', {'project_id': 'p'}));
    expect(week['changes'], 4);
    expect(week['by_kind'], {'labeled': 3, 'reviewApproved': 1});
    expect(week['by_person'], {'this device': 4});
    expect((week['latest'] as List).first['item'], 'img_a.png');
    expect((week['latest'] as List).first['count'], 3);

    final month = _json(await h.call('recent_activity', {'project_id': 'p', 'days': 99}));
    expect(month['days'], 31);
    expect(month['changes'], 8);
    expect(month['by_person'], {'this device': 4, 'AI agent': 4});

    final none = _json(await handler(activity: (_) async => throw StateError('disk')).call('recent_activity', {'project_id': 'p'}));
    expect(none['note'], contains('No changes'));
  });

  test('앱에 연결된 처리기(기본 provider)도 질문 도구에 답한다', () async {
    await setUpContainer(_project());
    final h = c.read(agentToolHandlerProvider);
    expect(_json(await h.call('project_status', {'project_id': 'p'}))['items'], 6);
    expect(_json(await h.call('recent_activity', {'project_id': 'p'}))['changes'], 0);
    expect(_json(await h.call('get_quality', {'project_id': 'p'}))['team_project'], isFalse);
  });
}
