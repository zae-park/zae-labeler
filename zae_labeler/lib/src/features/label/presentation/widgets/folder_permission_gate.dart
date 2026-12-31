// lib/src/features/label/presentation/widgets/folder_permission_gate.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../../infra/infra_providers.dart';

import '../../../../core/models/project/project_model.dart';
import '../../../../infra/folder/folder_access.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 연결한 폴더를 쓰는 프로젝트라면, 라벨링을 시작하기 전에 폴더 접근을 확인합니다.
/// - 이미 허용됨 → 바로 [child]
/// - 허용 필요 → "접근 허용" 버튼(브라우저 권한 요청은 버튼 클릭 안에서만 가능)
/// - 이 브라우저에 연결 기록 없음 → "폴더 다시 연결"
class FolderPermissionGate extends ConsumerStatefulWidget {
  final Project project;
  final Widget child;

  const FolderPermissionGate({super.key, required this.project, required this.child});

  @override
  ConsumerState<FolderPermissionGate> createState() => _FolderPermissionGateState();
}

class _FolderPermissionGateState extends ConsumerState<FolderPermissionGate> {
  late final Set<String> _folders = folderIdsOf(widget.project);
  Map<String, FolderPermission>? _status;
  final Map<String, String?> _names = {};
  bool _skip = false;

  FolderAccess get _access => ref.read(folderAccessProvider);

  @override
  void initState() {
    super.initState();
    if (_folders.isNotEmpty) _refresh();
  }

  Future<void> _refresh() async {
    final status = <String, FolderPermission>{};
    for (final id in _folders) {
      status[id] = await _access.permission(id);
      _names[id] = await _access.nameOf(id);
    }
    if (mounted) setState(() => _status = status);
  }

  Future<void> _allow(String id) async {
    await _access.requestPermission(id);
    await _refresh();
  }

  Future<void> _relink(String id) async {
    await _access.relinkFolder(id);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    if (_folders.isEmpty || _skip) return widget.child;
    final status = _status;
    if (status == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (status.values.every((s) => s == FolderPermission.granted)) return widget.child;

    final l = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.project.name)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              Icon(LucideIcons.folderInput, size: 48, color: theme.colorScheme.primary),
              const SizedBox(height: 12),
              Text(l.folder_gateTitle, textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                _access.supported ? l.folder_gateBody : l.folder_unsupported,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 20),
              if (_access.supported)
                for (final e in status.entries)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Icon(LucideIcons.folder),
                              const SizedBox(width: 12),
                              Expanded(child: Text(_names[e.key] ?? l.folder_unknown, style: theme.textTheme.titleSmall)),
                              if (e.value == FolderPermission.granted) Chip(avatar: const Icon(LucideIcons.check, size: 18), label: Text(l.folder_ready)),
                            ],
                          ),
                          if (e.value == FolderPermission.missing) ...[const SizedBox(height: 8), Text(l.folder_missing, style: theme.textTheme.bodySmall)],
                          if (e.value != FolderPermission.granted) ...[
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: e.value == FolderPermission.missing
                                  ? FilledButton(onPressed: () => _relink(e.key), child: Text(l.folder_relink))
                                  : FilledButton(key: ValueKey('allow-${e.key}'), onPressed: () => _allow(e.key), child: Text(l.folder_allow)),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
              const SizedBox(height: 12),
              TextButton(onPressed: () => setState(() => _skip = true), child: Text(l.folder_continue)),
            ],
          ),
        ),
      ),
    );
  }
}
