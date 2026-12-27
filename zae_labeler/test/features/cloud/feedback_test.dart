// test/features/cloud/feedback_test.dart
//
// 의견·기능 요청 보내기: 로그인 여부, 보내는 내용, 데스크톱 Drive 요청 진입점.
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/features/auth/application/auth_provider.dart';
import 'package:zae_labeler/src/features/cloud/application/app_features.dart';
import 'package:zae_labeler/src/features/cloud/application/feedback.dart';
import 'package:zae_labeler/src/features/cloud/presentation/feedback_dialog.dart';

import '../../support/fake_auth.dart';

class _MemFeedback implements FeedbackService {
  final sent = <FeedbackEntry>[];
  bool fail = false;
  final guestSent = <FeedbackEntry>[];
  String? guestUid;
  @override
  Future<FeedbackSendResult> send(FeedbackEntry e, {bool anonymous = false}) async {
    if (fail) throw StateError('offline');
    final uid = anonymous ? (guestUid ??= 'guest1') : e.uid;
    final id = feedbackDocId(uid, e.kind, e.topic, e.text);
    if (sent.any((x) => x.id == id)) return FeedbackSendResult.duplicate;
    final saved = FeedbackEntry(
      id: id,
      uid: uid,
      email: e.email,
      kind: e.kind,
      text: e.text,
      topic: e.topic,
      platform: e.platform,
      lang: e.lang,
      createdAt: e.createdAt,
    );
    sent.add(saved);
    if (anonymous) guestSent.add(saved);
    return FeedbackSendResult.sent;
  }

  @override
  Future<String?> anonymousUid() async => guestUid;

  @override
  Future<List<FeedbackEntry>> list() async => sent;
  @override
  Future<void> dismiss(FeedbackEntry e) async => sent.remove(e);
  @override
  Future<List<FeedbackEntry>> mine(String uid, {bool anonymous = false}) async => sortFeedback([
    for (final e in sent)
      if (e.uid == uid) e,
  ]);
  @override
  Future<void> respond(FeedbackEntry e, {required FeedbackStatus status, required String reply}) async {
    final i = sent.indexWhere((x) => x.id == e.id);
    sent[i] = FeedbackEntry(id: e.id, uid: e.uid, kind: e.kind, text: e.text, createdAt: e.createdAt, status: status, reply: reply);
  }
}

void main() {
  late _MemFeedback service;

  Future<void> pump(
    WidgetTester tester, {
    bool signedIn = true,
    bool guestOn = false,
    String topic = '',
    String text = '',
    Widget? body,
    List<FeedbackEntry> seed = const [],
    String? guestUid,
  }) async {
    service = _MemFeedback()
      ..sent.addAll(seed)
      ..guestUid = guestUid;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => FakeAuth(signedIn ? FakeUser() : null)),
          feedbackServiceProvider.overrideWithValue(service),
          appFeaturesProvider.overrideWith((ref) async => guestOn ? const AppFeatures(anonymousFeedback: true) : AppFeatures.off),
          isAdminProvider.overrideWithValue(true),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body:
                  body ??
                  TextButton(
                    onPressed: () => showFeedbackDialog(context, topic: topic, initialText: text),
                    child: const Text('open'),
                  ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (body == null) {
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('로그인했으면 종류와 글을 보내고, 계정 이메일·기기·언어가 함께 간다', (tester) async {
    await pump(tester);
    expect(tester.widget<FilledButton>(find.byKey(const Key('feedback-send'))).onPressed, isNull, reason: '빈 글은 못 보냄');
    await tester.tap(find.text('Problem'));
    await tester.enterText(find.byKey(const Key('feedback-text')), '  Export is slow  ');
    await tester.pump();
    await tester.tap(find.byKey(const Key('feedback-send')));
    await tester.pumpAndSettle();

    expect(service.sent, hasLength(1));
    final e = service.sent.single;
    expect(e.kind, FeedbackKind.problem);
    expect(e.text, 'Export is slow');
    expect(e.uid, 'u1');
    expect(e.email, 'zae@example.com');
    expect(e.lang, 'en');
    expect(e.platform, isNotEmpty);
    expect(find.byType(FeedbackDialog), findsNothing);
    expect(find.text('Thanks! Your message was sent.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3)); // 알림 닫기
  });

  testWidgets('화면에서 미리 채운 주제·글(데스크톱 Drive 요청)', (tester) async {
    await pump(tester, topic: FeedbackTopic.desktopDrive, text: 'Drive on desktop please');
    await tester.tap(find.byKey(const Key('feedback-send')));
    await tester.pumpAndSettle();
    expect(service.sent.single.topic, 'desktop_drive');
    expect(service.sent.single.kind, FeedbackKind.feature);
    expect(service.sent.single.text, 'Drive on desktop please');
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('보내지 못하면 창을 닫지 않고 알린다', (tester) async {
    await pump(tester, text: 'x');
    service.fail = true;
    await tester.tap(find.byKey(const Key('feedback-send')));
    await tester.pumpAndSettle();
    expect(find.byType(FeedbackDialog), findsOneWidget);
    expect(find.textContaining("Couldn't send it"), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('로그인하지 않았으면 로그인을 권하고, 공개 GitHub 이슈 안내를 보여 준다', (tester) async {
    await pump(tester, signedIn: false);
    expect(find.byKey(const Key('feedback-sign-in-needed')), findsOneWidget);
    expect(find.byKey(const Key('feedback-github')), findsOneWidget);
    expect(find.textContaining('public'), findsOneWidget);
    expect(find.byKey(const Key('feedback-text')), findsNothing);
    expect(find.byKey(const Key('feedback-sign-in')), findsOneWidget);
  });

  testWidgets('"이게 필요해요" 버튼은 주제와 첫 문장을 채워 연다', (tester) async {
    await pump(
      tester,
      body: const FeedbackRequestLink(topic: FeedbackTopic.exportFormat, initialText: 'Export as VOC: '),
    );
    await tester.tap(find.byKey(const ValueKey('feedback-request-export_format')));
    await tester.pumpAndSettle();
    expect(find.text('Export as VOC: '), findsOneWidget);
    await tester.tap(find.byKey(const Key('feedback-send')));
    await tester.pumpAndSettle();
    expect(service.sent.single.topic, 'export_format');
    await tester.pump(const Duration(seconds: 3));
  });

  final seed = [
    FeedbackEntry(id: 'a', uid: 'u1', kind: FeedbackKind.feature, text: 'Old idea', createdAt: DateTime(2026, 1, 1)),
    FeedbackEntry(id: 'b', uid: 'u1', kind: FeedbackKind.problem, text: 'New bug', createdAt: DateTime(2026, 2, 1)),
    FeedbackEntry(id: 'c', uid: 'someone', kind: FeedbackKind.other, text: 'Not mine', createdAt: DateTime(2026, 3, 1)),
  ];

  testWidgets('운영자가 상태와 답을 남기면, 보낸 사람의 "내 의견"에 보인다', (tester) async {
    await pump(
      tester,
      body: const SingleChildScrollView(child: FeedbackList()),
      seed: seed,
    );
    await tester.tap(find.byKey(const ValueKey('feedback-respond-a')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('feedback-status-planned')));
    await tester.enterText(find.byKey(const Key('feedback-reply')), 'Coming in the next version');
    await tester.tap(find.byKey(const Key('feedback-reply-save')));
    await tester.pumpAndSettle();
    final a = service.sent.firstWhere((e) => e.id == 'a');
    expect(a.status, FeedbackStatus.planned);
    expect(a.reply, 'Coming in the next version');
    expect(a.isNew, isFalse);
    expect(service.sent.where((e) => e.isNew).length, 2);

    await pump(
      tester,
      body: const SingleChildScrollView(child: MyFeedbackCard()),
      seed: service.sent.toList(),
    );
    expect(find.text('Not mine'), findsNothing);
    expect(find.text('New bug'), findsOneWidget);
    expect(find.text('Planned'), findsOneWidget);
    expect(find.text('Received'), findsOneWidget);
    expect(find.text('Reply: Coming in the next version'), findsOneWidget);
    expect(tester.getTopLeft(find.text('New bug')).dy, lessThan(tester.getTopLeft(find.text('Old idea')).dy), reason: '최신순');
  });

  testWidgets('"내 의견": 보낸 것이 없으면 안내하고, 보내기 버튼이 있다', (tester) async {
    await pump(tester, body: const SingleChildScrollView(child: MyFeedbackCard()));
    expect(find.textContaining("haven't sent any feedback"), findsOneWidget);
    await tester.tap(find.byKey(const Key('my-feedback-send')));
    await tester.pumpAndSettle();
    expect(find.byType(FeedbackDialog), findsOneWidget);
  });

  testWidgets('같은 글을 다시 보내면 한 건만 남고 "이미 받았어요"라고 알린다', (tester) async {
    await pump(tester, text: 'Add VOC export');
    await tester.tap(find.byKey(const Key('feedback-send')));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('feedback-text')), '  add  VOC   export ');
    await tester.pump();
    await tester.tap(find.byKey(const Key('feedback-send')));
    await tester.pumpAndSettle();
    expect(service.sent, hasLength(1));
    expect(find.text('We already have this one. Thanks!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('운영자가 켜면 로그인하지 않아도 익명으로 보내고(이메일 없음), 1분 안에는 다시 못 보낸다', (tester) async {
    await pump(tester, signedIn: false, guestOn: true, text: 'Guest idea');
    expect(find.byKey(const Key('feedback-guest-note')), findsOneWidget);
    expect(find.byKey(const Key('feedback-sign-in-needed')), findsNothing);
    await tester.tap(find.byKey(const Key('feedback-send')));
    await tester.pumpAndSettle();
    expect(service.guestSent.single.uid, 'guest1');
    expect(service.guestSent.single.email, isEmpty);
    expect(service.sent.single.id, startsWith('guest1_'));
    await tester.pump(const Duration(seconds: 3));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('feedback-text')), 'Another one');
    await tester.pump();
    await tester.tap(find.byKey(const Key('feedback-send')));
    await tester.pumpAndSettle();
    expect(service.sent, hasLength(1), reason: '1분에 한 건');
    expect(find.textContaining('once a minute'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('익명으로 보낸 의견은 로그인하지 않아도 "내 의견"에 보인다', (tester) async {
    await pump(
      tester,
      signedIn: false,
      guestOn: true,
      body: const SingleChildScrollView(child: MyFeedbackCard()),
      seed: [
        FeedbackEntry(id: 'guest1_00000001', uid: 'guest1', kind: FeedbackKind.feature, text: 'From guest', reply: 'Thanks'),
        FeedbackEntry(id: 'u9_00000001', uid: 'u9', kind: FeedbackKind.feature, text: 'Someone else'),
      ],
      guestUid: 'guest1',
    );
    expect(find.text('From guest'), findsOneWidget);
    expect(find.text('Reply: Thanks'), findsOneWidget);
    expect(find.text('Someone else'), findsNothing);
  });
}
