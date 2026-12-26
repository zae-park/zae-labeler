// lib/src/features/label/presentation/pages/labeling_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../../core/models/project/project_model.dart';
import '../labeling_mode_registry.dart';
import '../../../cloud/cloud.dart';
import '../../application/labeling_providers.dart';
import '../widgets/dispute_banner.dart';
import '../widgets/folder_permission_gate.dart';

/// 라벨링 진입 페이지.
/// VM 생성·초기화·dispose는 [labelingViewModelProvider]가 담당하고,
/// 이 페이지는 상태(로딩/에러/데이터)에 따라 모드별 페이지를 보여주기만 합니다.
class LabelingPage extends StatelessWidget {
  final Project project;

  /// 처음 열 위치(검수 화면에서 항목을 눌러 들어올 때). 없으면 첫 항목.
  final int? initialIndex;

  const LabelingPage({super.key, required this.project, this.initialIndex});

  /// 연결한 폴더를 쓰면 접근을 먼저 확인한 뒤 데이터를 읽기 시작합니다.
  @override
  Widget build(BuildContext context) => FolderPermissionGate(
    project: project,
    child: _LabelingBody(project: project, initialIndex: initialIndex),
  );
}

class _LabelingBody extends ConsumerStatefulWidget {
  final Project project;
  final int? initialIndex;

  const _LabelingBody({required this.project, this.initialIndex});

  @override
  ConsumerState<_LabelingBody> createState() => _LabelingBodyState();
}

class _LabelingBodyState extends ConsumerState<_LabelingBody> {
  bool _jumped = false;

  @override
  Widget build(BuildContext context) {
    final project = widget.project;
    final provider = labelingViewModelProvider(project);
    final state = ref.watch(provider);

    return state.when(
      data: (vm) {
        final target = widget.initialIndex;
        if (!_jumped && target != null && target > 0 && target < vm.totalCount) {
          _jumped = true;
          WidgetsBinding.instance.addPostFrameCallback((_) => vm.jumpTo(target));
        }
        // 공동 작업 의견 불일치가 있으면 앱바 아래에 알림을 띄웁니다.
        return Stack(
          children: [
            Positioned.fill(child: buildLabelingPage(project.mode, vm)),
            Positioned(
              top: MediaQuery.paddingOf(context).top + kToolbarHeight + 8,
              left: 12,
              right: 12,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DriveSyncBanner(project: project, currentItemId: () => vm.currentItemId, onDownloaded: vm.reloadFiles),
                      DisputeBanner(vm: vm),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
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
                FilledButton.icon(onPressed: () => ref.invalidate(provider), icon: const Icon(Icons.refresh_rounded), label: Text(context.l10n.common_retry)),
              ],
            ),
          ),
        );
      },
    );
  }
}
