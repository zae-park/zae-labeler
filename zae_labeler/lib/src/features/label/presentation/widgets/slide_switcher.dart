// lib/src/features/label/presentation/widgets/slide_switcher.dart
//
// 항목을 넘길 때 옆으로 밀려 나가고 들어오는 전환.
// 다음 항목이면 오른쪽에서 들어오고(지금 화면은 왼쪽으로), 이전 항목이면 반대로 움직입니다.
// 손가락 밀기·버튼·키보드 어느 쪽으로 넘겨도 같은 방향 감각을 줍니다. "동작 줄이기" 설정이면 바로 바뀝니다.
import 'package:material_ui/material_ui.dart';

class SlideSwitcher extends StatefulWidget {
  /// 지금 보여 주는 항목 번호. 바뀌면 전환합니다.
  final int index;
  final Widget child;
  final Duration duration;

  const SlideSwitcher({super.key, required this.index, required this.child, this.duration = const Duration(milliseconds: 220)});

  @override
  State<SlideSwitcher> createState() => _SlideSwitcherState();
}

class _SlideSwitcherState extends State<SlideSwitcher> {
  int _dir = 1; // +1: 다음(오른쪽에서 들어옴), -1: 이전

  @override
  void didUpdateWidget(SlideSwitcher old) {
    super.didUpdateWidget(old);
    if (widget.index != old.index) _dir = widget.index > old.index ? 1 : -1;
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final key = ValueKey<int>(widget.index);
    return ClipRect(
      child: AnimatedSwitcher(
        duration: reduce ? Duration.zero : widget.duration,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, if (current != null) current]),
        transitionBuilder: (child, animation) {
          // 들어오는 쪽은 _dir 방향에서, 나가는 쪽은 반대 방향으로(나가는 애니메이션은 1→0으로 거꾸로 돕니다).
          final incoming = child.key == key;
          final from = Offset(incoming ? _dir.toDouble() : -_dir.toDouble(), 0);
          return SlideTransition(
            position: Tween(begin: from, end: Offset.zero).animate(animation),
            child: child,
          );
        },
        child: KeyedSubtree(key: key, child: widget.child),
      ),
    );
  }
}
