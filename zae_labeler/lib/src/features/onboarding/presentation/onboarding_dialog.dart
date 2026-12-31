// lib/src/features/onboarding/presentation/onboarding_dialog.dart
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

class OnboardingDialog extends StatefulWidget {
  const OnboardingDialog({super.key});

  @override
  State<OnboardingDialog> createState() => _OnboardingDialogState();
}

class _OnboardingDialogState extends State<OnboardingDialog> {
  final PageController _pageController = PageController();
  static const _icons = [LucideIcons.hand, LucideIcons.folderOpen, LucideIcons.tag];
  List<String> _pages(BuildContext context) => [context.l10n.onboarding_welcome, context.l10n.onboarding_project, context.l10n.onboarding_label];
  int _currentPage = 0;

  void _nextPage() {
    if (_currentPage < _icons.length - 1) {
      _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.ease);
    } else {
      Navigator.of(context).pop(); // 종료
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.ease);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 48, vertical: 64), // 🔧 좌우 여백 확보
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusLg)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480), // ✅ 너비 제한
        child: SizedBox(
          height: 280,
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _icons.length,
                  onPageChanged: (index) => setState(() => _currentPage = index),
                  itemBuilder: (context, index) => Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(_icons[index], size: 40, color: Theme.of(context).colorScheme.primary),
                        const SizedBox(height: 16),
                        Text(_pages(context)[index], textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween, // 또는 spaceEvenly
                  children: [
                    Text(
                      "${_currentPage + 1} / ${_icons.length}",
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.bold),
                    ),
                    Row(
                      children: [
                        if (_currentPage != 0) IconButton(icon: const Icon(LucideIcons.arrowLeft), onPressed: _previousPage),
                        IconButton(icon: Icon((_currentPage != _icons.length - 1) ? LucideIcons.arrowRight : LucideIcons.check), onPressed: _nextPage),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
