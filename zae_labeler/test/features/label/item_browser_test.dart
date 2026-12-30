// test/features/label/item_browser_test.dart
//
// 대용량 데이터 대응: 썸네일 로더(동시성·우선순위·취소·LRU), 항목 찾기(번호/이름 검색, 상태 필터, 휴대폰 시트),
// 상태 개수 증분 관리.
import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/cloud/domain/label_dispute.dart';
import 'package:zae_labeler/src/features/cloud/application/collab_providers.dart';
import 'package:zae_labeler/src/features/cloud/application/label_disputes.dart';
import 'package:zae_labeler/src/features/label/application/export/image_codec.dart';
import 'package:zae_labeler/src/features/label/application/labeling_providers.dart';
import 'package:zae_labeler/src/features/label/presentation/pages/labeling_page.dart';
import 'package:zae_labeler/src/features/label/application/view_models/classification_labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/application/view_models/thumbnail_loader.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import '../../support/in_memory_storage_helper.dart';

DataInfo _info(String id) => DataInfo(id: id, fileName: '$id.png');

void main() {
  group('ThumbnailLoader', () {
    test('동시에 정해진 개수만 읽고, 최근 요청을 먼저 처리한다', () async {
      final started = <String>[];
      final gates = <String, Completer<Uint8List?>>{};
      final loader = ThumbnailLoader(
        concurrency: 2,
        readBytes: (info) {
          started.add(info.id);
          return (gates[info.id] = Completer<Uint8List?>()).future;
        },
        encode: (src, size) async => src,
      );
      addTearDown(loader.dispose);

      final results = <String, Uint8List?>{};
      for (final id in ['a', 'b', 'c', 'd']) {
        loader.request(_info(id)).then((v) => results[id] = v);
      }
      expect(started, ['a', 'b'], reason: '동시 2개');
      expect(loader.pendingCount, 2);

      gates['a']!.complete(Uint8List.fromList([1]));
      await Future<void>.delayed(Duration.zero);
      expect(started, ['a', 'b', 'd'], reason: '대기열에서 가장 최근 요청(d)을 먼저');

      loader.cancel('c');
      expect(loader.pendingCount, 0);
      gates['b']!.complete(Uint8List.fromList([2]));
      gates['d']!.complete(null);
      await Future<void>.delayed(Duration.zero);

      expect(started, ['a', 'b', 'd'], reason: '취소한 c는 읽지 않음');
      expect(results['a'], [1]);
      expect(results['c'], isNull);
      expect(loader.cached('a'), [1]);
      expect(loader.hasFailed('d'), isTrue);

      // 실패한 항목은 다시 읽지 않음
      expect(await loader.request(_info('d')), isNull);
      expect(started.where((s) => s == 'd'), hasLength(1));
    });

    test('LRU: 용량을 넘으면 가장 오래 안 쓴 썸네일부터 버린다', () async {
      final loader = ThumbnailLoader(capacity: 2, readBytes: (info) async => Uint8List.fromList(info.id.codeUnits), encode: (src, size) async => src);
      addTearDown(loader.dispose);
      await loader.request(_info('a'));
      await loader.request(_info('b'));
      loader.cached('a'); // a를 최근 사용으로
      await loader.request(_info('c'));
      expect(loader.cached('a'), isNotNull);
      expect(loader.cached('b'), isNull);
      expect(loader.cached('c'), isNotNull);
    });

    test('같은 항목을 여러 번 요청해도 한 번만 읽는다', () async {
      var reads = 0;
      final loader = ThumbnailLoader(
        readBytes: (info) async {
          reads++;
          return Uint8List(1);
        },
        encode: (src, size) async => src,
      );
      addTearDown(loader.dispose);
      await Future.wait([loader.request(_info('a')), loader.request(_info('a'))]);
      expect(reads, 1);
    });

    testWidgets('encodeThumbnail은 긴 변을 size 이하로 줄인다', (tester) async {
      await tester.runAsync(() async {
        final png = encodeGrayPng(400, 200, Uint8List(400 * 200));
        final thumb = await encodeThumbnail(png, 64);
        expect(thumb, isNotNull);
        final codec = await ui.instantiateImageCodec(thumb!);
        final frame = await codec.getNextFrame();
        expect(frame.image.width, 64);
        expect(frame.image.height, 32);
      });
    });
  });

  group('항목 찾기', () {
    late Project project;
    late ProviderContainer container;

    Future<ClassificationLabelingViewModel> pumpPage(
      WidgetTester tester, {
      Size size = const Size(1400, 1000),
      List<String> assignees = const [],
      String? uid,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({
        'labeling_guide_seen': const ['box', 'item', 'mask', 'pair', 'point', 'polygon', 'textSpan', 'timeSpan'],
      });
      final prefs = await SharedPreferences.getInstance();
      final png = base64Encode(encodeGrayPng(8, 8, Uint8List(64)));
      project = Project(
        id: 'p',
        name: 'Big',
        mode: LabelingMode.singleClassification,
        classes: const ['cat', 'dog'],
        dataInfos: [
          for (var i = 0; i < 40; i++) DataInfo(id: 'd$i', fileName: i == 25 ? 'special_shot.png' : 'img_$i.png', base64Content: 'data:image/png;base64,$png'),
        ],
        review: const ProjectReview({'d7': ReviewMark(ReviewStatus.needsFix, 'Blurry edge'), 'd9': ReviewMark.approved()}),
        assignees: assignees,
      );
      container = ProviderContainer(
        overrides: [
          storageHelperProvider.overrideWithValue(InMemoryStorageHelper()),
          localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
          sharedPreferencesProvider.overrideWithValue(prefs),
          // 테스트는 VM을 직접 부르므로 자동 넘김을 바로 합니다
          labelAdvanceDelayProvider.overrideWithValue(Duration.zero),
          if (uid != null) currentUidProvider.overrideWithValue(uid),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
            supportedLocales: AppLocalizations.supportedLocales,
            home: LabelingPage(project: project),
          ),
        ),
      );
      for (var i = 0; i < 20 && container.read(labelingViewModelProvider(project)).value == null; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 100));
      return container.read(labelingViewModelProvider(project)).requireValue as ClassificationLabelingViewModel;
    }

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('데스크톱: J로 열고 번호를 입력해 Enter로 이동한다', (tester) async {
      final vm = await pumpPage(tester);
      expect(find.byKey(const Key('item-browser-button')), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyJ);
      await settle(tester);
      expect(find.byKey(const Key('item-search')), findsOneWidget);
      expect(find.byKey(const ValueKey('item-row-0')), findsOneWidget);

      await tester.enterText(find.byKey(const Key('item-search')), '17');
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await settle(tester);

      expect(find.byKey(const Key('item-search')), findsNothing, reason: '이동하면 닫힘');
      expect(vm.currentIndex, 16);
    });

    testWidgets('이름 검색과 상태 필터', (tester) async {
      final vm = await pumpPage(tester);
      await vm.applyShortcut('cat'); // d0 완료
      await settle(tester);

      await tester.tap(find.byKey(const Key('item-browser-button')));
      await settle(tester);

      await tester.enterText(find.byKey(const Key('item-search')), 'special');
      await tester.pump();
      expect(find.byKey(const ValueKey('item-row-25')), findsOneWidget);
      expect(find.byKey(const ValueKey('item-row-0')), findsNothing);
      expect(find.text('1 of 40'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('item-search')), '');
      await tester.pump();
      expect(find.descendant(of: find.byKey(const ValueKey('item-filter-complete')), matching: find.text('Labeled 1')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey('item-filter-incomplete')), matching: find.text('Not labeled 39')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('item-filter-complete')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('item-filter-complete')));
      await tester.pump();
      expect(find.byKey(const ValueKey('item-row-0')), findsOneWidget);
      expect(find.byKey(const ValueKey('item-row-1')), findsNothing);

      await tester.ensureVisible(find.byKey(const ValueKey('item-filter-incomplete')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('item-filter-incomplete')));
      await tester.pump();
      expect(find.byKey(const ValueKey('item-row-0')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('item-row-1')));
      await settle(tester);
      expect(vm.currentIndex, 1);

      // 썸네일 보기 전환
      await tester.tap(find.byKey(const Key('item-browser-button')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('item-view-toggle')));
      await tester.pump();
      expect(find.byKey(const Key('item-grid')), findsOneWidget);
      expect(find.byKey(const ValueKey('item-tile-1')), findsOneWidget);
    });

    testWidgets('공동 작업 의견 불일치: 배너·후보 보기, 항목 찾기에서 검수 대기만 걸러 보고, 확정 알림은 닫으면 사라진다', (tester) async {
      await pumpPage(tester);
      Map<String, dynamic> entry(String id, String v, int day) => {
        'data_id': id,
        'mode': 'singleClassification',
        'labeled_at': DateTime(2026, 5, day).toIso8601String(),
        'label_data': {'label': v},
      };
      LabelDispute dispute(String id) => LabelDispute(
        itemId: id,
        entries: {'alice': entry(id, 'cat', 1), 'bob': entry(id, 'dog', 2)},
        createdAt: DateTime(2026, 5, 3),
        updatedAt: DateTime(2026, 5, 3),
      );
      await tester.runAsync(() => container.read(labelDisputesProvider.notifier).setProject('p', {'d0': dispute('d0'), 'd3': dispute('d3')}));
      await settle(tester);
      expect(find.byKey(const Key('dispute-banner')), findsOneWidget);
      expect(find.text('Labeled differently by Another member · awaiting review'), findsOneWidget);

      // 확정 권한이 없으면 후보만 봅니다.
      await tester.tap(find.byKey(const Key('dispute-open-dialog')));
      await settle(tester);
      expect(find.byKey(const Key('dispute-dialog')), findsOneWidget);
      expect(find.text('cat'), findsWidgets);
      expect(find.text('dog'), findsWidgets);
      expect(find.text('The owner or a reviewer can decide this.'), findsOneWidget);
      expect(find.byKey(const Key('dispute-note')), findsNothing);
      await tester.tap(find.text('Close'));
      await settle(tester);

      await tester.tap(find.byKey(const Key('item-browser-button')));
      await settle(tester);
      expect(find.byKey(const ValueKey('item-conflict-0')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('item-filter-conflict')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('item-filter-conflict')));
      await tester.pump();
      expect(find.byKey(const ValueKey('item-row-0')), findsOneWidget);
      expect(find.byKey(const ValueKey('item-row-3')), findsOneWidget);
      expect(find.byKey(const ValueKey('item-row-1')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('item-row-0')));
      await settle(tester);

      // 다른 기기에서 확정됨 → 결정과 메모를 한 번 보여 주고, 확인하면 닫힘
      final done = dispute('d0').copyWith(resolved: true, resolvedBy: 'alice', chosen: 'bob', note: 'dog it is', updatedAt: DateTime(2026, 5, 4));
      await tester.runAsync(() => container.read(labelDisputesProvider.notifier).putAll('p', [done]));
      await settle(tester);
      expect(find.byKey(const Key('dispute-banner')), findsNothing);
      expect(find.byKey(const Key('dispute-resolved-banner')), findsOneWidget);
      expect(find.text('Decided by Another member'), findsOneWidget);
      expect(find.textContaining('Note: dog it is'), findsOneWidget);
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const Key('dispute-dismiss')));
      });
      await settle(tester);
      expect(find.byKey(const Key('dispute-resolved-banner')), findsNothing);
    });

    testWidgets('항목 배정: 내가 맡은 항목만 걸러 보고, 배정에 없으면 필터가 없다', (tester) async {
      await pumpPage(tester, assignees: ['alice', 'bob'], uid: 'alice');
      final mine = [for (var i = 0; i < 40; i++) i].where((i) => project.isAssignedTo('d$i', 'alice')).toList();
      expect(mine.length, inInclusiveRange(1, 39));
      await tester.tap(find.byKey(const Key('item-browser-button')));
      await settle(tester);
      expect(find.text('Mine ${mine.length}'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('item-filter-mine')));
      await tester.pump();
      expect(find.byKey(ValueKey('item-row-${mine.first}')), findsOneWidget);
      final other = [for (var i = 0; i < 40; i++) i].firstWhere((i) => !mine.contains(i));
      expect(find.byKey(ValueKey('item-row-$other')), findsNothing);
    });

    testWidgets('항목 배정에 내가 없으면 내 담당 필터를 보이지 않는다', (tester) async {
      await pumpPage(tester, assignees: ['bob'], uid: 'alice');
      await tester.tap(find.byKey(const Key('item-browser-button')));
      await settle(tester);
      expect(find.byKey(const ValueKey('item-filter-mine')), findsNothing);
    });

    testWidgets('검수 메모로도 찾고, 메모에 맞으면 행에 메모를 보여 준다', (tester) async {
      await pumpPage(tester);
      await tester.tap(find.byKey(const Key('item-browser-button')));
      await settle(tester);
      await tester.enterText(find.byKey(const Key('item-search')), 'blurry');
      await tester.pump();
      expect(find.byKey(const ValueKey('item-row-7')), findsOneWidget);
      expect(find.text('1 of 40'), findsOneWidget);
      expect(find.text('img_7.png · Note: Blurry edge'), findsOneWidget);
    });

    testWidgets('휴대폰: 가운데 진행률을 누르면 항목 찾기 시트가 열린다', (tester) async {
      final vm = await pumpPage(tester, size: const Size(390, 844));
      await tester.tap(find.byKey(const Key('compact-progress')));
      await settle(tester);
      expect(find.byKey(const Key('item-search')), findsOneWidget);

      await tester.enterText(find.byKey(const Key('item-search')), 'special');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('item-row-25')));
      await settle(tester);
      expect(vm.currentIndex, 25);
      expect(find.byKey(const Key('item-search')), findsNothing);
    });

    testWidgets('완료 개수는 라벨을 바꿀 때마다 증분으로 맞게 유지된다', (tester) async {
      final vm = await pumpPage(tester);
      expect(vm.completeCount, 0);
      await vm.applyShortcut('cat');
      expect(vm.completeCount, 1);
      await vm.jumpTo(0); // 자동 다음으로 넘어갔으므로 되돌아감
      await vm.toggleLabel('dog'); // 같은 항목을 다른 클래스로 → 여전히 1
      expect(vm.completeCount, 1);
      await vm.jumpTo(0);
      await vm.toggleLabel('dog'); // 해제 → 0
      expect(vm.completeCount, 0);
      expect(vm.incompleteCount, 40);
    });
  });
}
