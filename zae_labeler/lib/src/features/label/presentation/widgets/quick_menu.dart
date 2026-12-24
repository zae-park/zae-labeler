// lib/src/features/label/presentation/widgets/quick_menu.dart
//
// 라벨링 캔버스 공용 빠른 메뉴: 누른 자리 근처에 뜨는 작은 카드.
// 데스크톱은 오른쪽 클릭·휠(가운데 버튼) 클릭, 터치는 길게 누르기로 엽니다.
// 박스·다각형·키포인트 페이지가 상황에 맞는 클래스 칩과 동작을 넘겨 씁니다.
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

/// 터치(손가락·펜)로 누를 때 점·모서리를 잡는 거리. 마우스보다 넉넉하게 둡니다.
const double kTouchHitRadius = 24;

/// 포인터 종류에 맞는 잡기 거리.
double hitRadiusFor(PointerDeviceKind? kind, double mouseRadius) =>
    kind == PointerDeviceKind.touch || kind == PointerDeviceKind.stylus || kind == PointerDeviceKind.invertedStylus ? kTouchHitRadius : mouseRadius;

/// 휴대폰·태블릿처럼 손가락으로 쓰는 환경인지(안내 문구·손잡이 크기에 씁니다).
bool isTouchPlatform(BuildContext context) =>
    defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS || MediaQuery.sizeOf(context).width < 600;

/// [globalPosition] 근처에 [child]를 띄웁니다. 바깥을 누르면 닫힙니다.
Future<T?> showNearPoint<T>(BuildContext context, Offset globalPosition, Widget child) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black12,
    transitionDuration: const Duration(milliseconds: 120),
    pageBuilder: (dialogContext, _, _) => CustomSingleChildLayout(delegate: NearPointLayout(globalPosition, MediaQuery.paddingOf(dialogContext)), child: child),
    transitionBuilder: (_, anim, _, child) => FadeTransition(
      opacity: anim,
      child: ScaleTransition(scale: Tween(begin: 0.92, end: 1.0).animate(anim), child: child),
    ),
  );
}

/// 누른 점 오른쪽 아래에 두되, 화면 밖으로 나가면 반대쪽으로 붙입니다.
class NearPointLayout extends SingleChildLayoutDelegate {
  final Offset point;
  final EdgeInsets padding;

  NearPointLayout(this.point, this.padding);

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(Size((constraints.maxWidth - 16).clamp(0, 320), constraints.maxHeight - padding.vertical - 16));

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    var x = point.dx + 8, y = point.dy + 8;
    if (x + childSize.width > size.width - 8) x = point.dx - childSize.width - 8;
    if (y + childSize.height > size.height - padding.bottom - 8) y = point.dy - childSize.height - 8;
    return Offset(x.clamp(8, size.width - childSize.width - 8), y.clamp(padding.top + 8, size.height - childSize.height - 8));
  }

  @override
  bool shouldRelayout(NearPointLayout old) => old.point != point || old.padding != padding;
}

/// 빠른 메뉴의 클래스(또는 점 이름) 칩 하나.
typedef QuickChip = ({String label, Color color, bool selected, bool done, VoidCallback onTap});

/// 빠른 메뉴의 동작 한 줄.
typedef QuickAction = ({String key, IconData icon, String label, VoidCallback? onTap, bool destructive});

QuickAction quickAction(String key, IconData icon, String label, VoidCallback? onTap, {bool destructive = false}) =>
    (key: key, icon: icon, label: label, onTap: onTap, destructive: destructive);

/// 박스·다각형·키포인트가 함께 쓰는 빠른 메뉴. 무엇이든 고르면 닫힙니다.
Future<void> showLabelQuickMenu(
  BuildContext context,
  Offset globalPosition, {
  String? title,
  List<QuickChip> chips = const [],
  List<QuickAction> actions = const [],
}) {
  return showNearPoint<void>(context, globalPosition, _LabelQuickMenu(title: title, chips: chips, actions: actions));
}

class _LabelQuickMenu extends StatelessWidget {
  final String? title;
  final List<QuickChip> chips;
  final List<QuickAction> actions;

  const _LabelQuickMenu({required this.title, required this.chips, required this.actions});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    void close() => Navigator.of(context).pop();
    void run(VoidCallback f) {
      close();
      f();
    }

    return Material(
      key: const Key('label-quick-menu'),
      elevation: 8,
      color: theme.colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                child: Text(title!, style: theme.textTheme.labelLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            if (chips.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var i = 0; i < chips.length; i++)
                      ChoiceChip(
                        key: ValueKey('quick-chip-$i'),
                        visualDensity: VisualDensity.compact,
                        avatar: CircleAvatar(
                          backgroundColor: chips[i].color,
                          child: chips[i].done ? const Icon(Icons.check_rounded, size: 12, color: Colors.white) : null,
                        ),
                        label: Text(chips[i].label),
                        selected: chips[i].selected,
                        onSelected: (_) => run(chips[i].onTap),
                      ),
                  ],
                ),
              ),
            if (chips.isNotEmpty && actions.isNotEmpty) const Divider(height: 12),
            for (final a in actions)
              ListTile(
                key: ValueKey('quick-${a.key}'),
                dense: true,
                visualDensity: VisualDensity.compact,
                enabled: a.onTap != null,
                leading: Icon(a.icon, size: 20, color: a.destructive && a.onTap != null ? theme.colorScheme.error : null),
                title: Text(a.label, style: a.destructive && a.onTap != null ? TextStyle(color: theme.colorScheme.error) : null),
                onTap: a.onTap == null ? null : () => run(a.onTap!),
              ),
          ],
        ),
      ),
    );
  }
}

/// 모드 패널의 칩 줄: 넓으면 여러 줄로 감싸고, 휴대폰에서는 한 줄 가로 스크롤로 높이를 아낍니다.
class ChipStrip extends StatelessWidget {
  final List<Widget> children;
  final bool wrap;

  const ChipStrip({super.key, required this.children, required this.wrap});

  @override
  Widget build(BuildContext context) {
    if (wrap) return Wrap(spacing: 8, runSpacing: 8, children: children);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(width: 8), children[i]],
        ],
      ),
    );
  }
}

/// 휴대폰: 패널에 다 못 싣는 객체 목록을 아래 시트로 엽니다. [build]는 VM이 바뀔 때마다 다시 그립니다.
Future<void> showObjectListSheet(BuildContext context, {required Listenable listenable, required String title, required WidgetBuilder build}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.6),
        child: ListenableBuilder(
          listenable: listenable,
          builder: (c, _) => Column(
            key: const Key('object-list-sheet'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(title, style: Theme.of(c).textTheme.titleMedium),
              ),
              Flexible(
                child: SingleChildScrollView(padding: const EdgeInsets.symmetric(horizontal: 16), child: build(c)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// 휴대폰 패널의 "목록 (n)" 버튼.
class ObjectListButton extends StatelessWidget {
  final String label;
  final int count;
  final VoidCallback onPressed;

  const ObjectListButton({super.key, required this.label, required this.count, required this.onPressed});

  @override
  Widget build(BuildContext context) => TextButton.icon(
    key: const Key('object-list-button'),
    icon: const Icon(Icons.list_alt_rounded, size: 18),
    label: Text('$label ($count)'),
    onPressed: onPressed,
  );
}

/// 입력 방법 안내: 터치 환경과 마우스 환경에 맞는 문구를 고릅니다.
String canvasInputHint(BuildContext context) => isTouchPlatform(context) ? context.l10n.canvas_inputHintTouch : context.l10n.canvas_inputHintDesktop;
