import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

class NotFoundPage extends StatefulWidget {
  const NotFoundPage({super.key});

  @override
  State<NotFoundPage> createState() => _NotFoundPageState();
}

class _NotFoundPageState extends State<NotFoundPage> {
  Timer? _redirectTimer;

  @override
  void initState() {
    super.initState();

    // ⏳ 5초 후 자동 리디렉션
    _redirectTimer = Timer(const Duration(seconds: 5), _redirectToHome);
  }

  void _redirectToHome() {
    if (mounted) {
      Navigator.of(context).pushReplacementNamed('/');
    }
  }

  @override
  void dispose() {
    _redirectTimer?.cancel(); // ✅ 사용자가 수동 이동 시 타이머 제거
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('404 · ${context.l10n.notFound_title}')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(context.l10n.notFound_message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 24),
            FilledButton.icon(icon: const Icon(LucideIcons.house), label: Text(context.l10n.notFound_goHome), onPressed: _redirectToHome),
          ],
        ),
      ),
    );
  }
}
