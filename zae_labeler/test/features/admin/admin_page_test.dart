// test/features/admin/admin_page_test.dart
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/features/admin/application/admin_stats.dart';
import 'package:zae_labeler/src/features/admin/presentation/admin_page.dart';
import 'package:zae_labeler/src/features/cloud/application/app_features.dart';

const _delegates = [
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

class FakeStats implements AdminStatsService {
  final Object? error;
  int calls = 0;
  FakeStats({this.error});

  @override
  Future<AdminStats> load({required DateTime now}) async {
    calls++;
    if (error != null) throw error!;
    return const AdminStats(sharedProjects: 5, sharedActive7d: 2, activeInvites: 3);
  }
}

class FakeRequests implements FeatureRequestService {
  final items = [FeatureRequest(feature: 'collab_data', uid: 'u1', name: 'Kim', email: 'k@x.com', requestedAt: DateTime(2026, 12, 1))];

  @override
  Future<void> dismiss(FeatureRequest r) async => items.removeWhere((e) => e.uid == r.uid);
  @override
  Future<bool> hasRequested(String feature, String uid) async => false;
  @override
  Future<List<FeatureRequest>> list() async => List.of(items);
  @override
  Future<void> request(FeatureRequest r) async {}
}

Future<void> pump(
  WidgetTester t, {
  required AdminStatsService stats,
  FakeRequests? requests,
  Locale locale = const Locale('en'),
  Size size = const Size(1200, 900),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        isAdminProvider.overrideWithValue(true),
        appFeaturesProvider.overrideWith((ref) async => const AppFeatures(collabData: false, admins: {'a', 'b'})),
        adminStatsServiceProvider.overrideWithValue(stats),
        featureRequestServiceProvider.overrideWithValue(requests ?? FakeRequests()),
      ],
      child: MaterialApp(locale: locale, localizationsDelegates: _delegates, supportedLocales: AppLocalizations.supportedLocales, home: const AdminPage()),
    ),
  );
  await t.pumpAndSettle();
}

String _value(WidgetTester t, String key) {
  final texts = t.widgetList<Text>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text))).map((e) => e.data).toList();
  return texts.join('|');
}

void main() {
  testWidgets('요약 개수·스위치·요청 목록·바로 가기를 보여 주고 새로 고침한다', (t) async {
    final stats = FakeStats();
    final requests = FakeRequests();
    await pump(t, stats: stats, requests: requests);
    expect(_value(t, 'admin-stat-requests'), contains('1'));
    expect(_value(t, 'admin-stat-shared'), contains('5'));
    expect(_value(t, 'admin-stat-shared'), contains('2 active in 7 days'));
    expect(_value(t, 'admin-stat-invites'), contains('3'));
    expect(find.textContaining('Off · 2 operators'), findsOneWidget);
    expect(find.text('Kim'), findsOneWidget);
    expect(find.byKey(const Key('admin-stats-error')), findsNothing);

    await t.scrollUntilVisible(find.byKey(const Key('admin-link-actions')), 200);
    expect(find.byKey(const Key('admin-link-users')), findsOneWidget);

    await t.scrollUntilVisible(find.byKey(const ValueKey('feature-request-done-u1')), -200);
    await t.tap(find.byKey(const ValueKey('feature-request-done-u1')));
    await t.pumpAndSettle();
    expect(find.text('Kim'), findsNothing);
    expect(_value(t, 'admin-stat-requests'), contains('0'));

    await t.tap(find.byKey(const Key('admin-refresh')));
    await t.pumpAndSettle();
    expect(stats.calls, 2);
  });

  testWidgets('규칙이 배포되지 않아 거부되면 배포 안내를 보여 준다', (t) async {
    await pump(t, stats: FakeStats(error: const AdminStatsDenied()));
    expect(find.byKey(const Key('admin-stats-error')), findsOneWidget);
    expect(find.textContaining('firebase deploy --only firestore:rules'), findsOneWidget);
    expect(_value(t, 'admin-stat-shared'), contains('–'));
  });

  testWidgets('좁은 화면(한국어)에서도 넘치지 않는다', (t) async {
    await pump(t, stats: FakeStats(), locale: const Locale('ko'), size: const Size(360, 780));
    expect(t.takeException(), isNull);
    expect(find.text('운영자 화면'), findsOneWidget);
    expect(_value(t, 'admin-stat-shared'), contains('최근 7일 활동 2'));
  });
}
