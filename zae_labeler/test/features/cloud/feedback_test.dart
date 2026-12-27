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
  @override
  Future<void> send(FeedbackEntry e) async {
    if (fail) throw StateError('offline');
    sent.add(e);
  }

  @override
  Future<List<FeedbackEntry>> list() async => sent;
  @override
  Future<void> dismiss(FeedbackEntry e) async => sent.remove(e);
}

void main() {
  late _MemFeedback service;

  Future<void> pump(WidgetTester tester, {bool signedIn = true, String topic = '', String text = ''}) async {
    service = _MemFeedback();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => FakeAuth(signedIn ? FakeUser() : null)),
          feedbackServiceProvider.overrideWithValue(service),
          appFeaturesProvider.overrideWith((ref) async => AppFeatures.off),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showFeedbackDialog(context, topic: topic, initialText: text),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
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
}
