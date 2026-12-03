// lib/src/features/label/ui/pages/labeling_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/common/i18n.dart';

import '../../../../core/models/project/project_model.dart';
import '../../modes/labeling_mode_registry.dart';
import '../../providers/labeling_providers.dart';
import '../widgets/folder_permission_gate.dart';

/// 라벨링 진입 페이지.
/// VM 생성·초기화·dispose는 [labelingViewModelProvider]가 담당하고,
/// 이 페이지는 상태(로딩/에러/데이터)에 따라 모드별 페이지를 보여주기만 합니다.
class LabelingPage extends StatelessWidget {
  final Project project;

  const LabelingPage({super.key, required this.project});

  /// 연결한 폴더를 쓰면 접근을 먼저 확인한 뒤 데이터를 읽기 시작합니다.
  @override
  Widget build(BuildContext context) => FolderPermissionGate(
    project: project,
    child: _LabelingBody(project: project),
  );
}

class _LabelingBody extends ConsumerWidget {
  final Project project;

  const _LabelingBody({required this.project});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = labelingViewModelProvider(project);
    final state = ref.watch(provider);

    return state.when(
      data: (vm) => labelingModeSpecFor(project.mode).buildPage(vm),
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, stack) {
        debugPrint('❌ Labeling init error: $error\n$stack');
        return Scaffold(
          appBar: AppBar(title: Text(project.name)),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, size: 40, color: Theme.of(context).colorScheme.error),
                const SizedBox(height: 12),
                Text(context.l10n.labeling_initFailed, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text('$error', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 16),
                FilledButton.icon(onPressed: () => ref.invalidate(provider), icon: const Icon(Icons.refresh), label: Text(context.l10n.common_retry)),
              ],
            ),
          ),
        );
      },
    );
  }
}
