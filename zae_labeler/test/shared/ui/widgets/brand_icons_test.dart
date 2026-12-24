import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/widgets/brand_icons.dart';

void main() {
  test('SVG 경로: 상대·절대·곡선·호를 읽는다', () {
    final square = svgPath('M1 1h2v2H1z').getBounds();
    expect(square, const Rect.fromLTRB(1, 1, 3, 3));
    final smooth = svgPath('M0 0c1 0 2 1 2 2s1 2 2 2').getBounds();
    expect(smooth.right, closeTo(4, 1e-9));
    final arc = svgPath('M0 8A8 8 0 0 1 16 8').getBounds();
    expect(arc.top, closeTo(0, 0.01), reason: '위로 볼록한 반원');
  });

  testWidgets('브랜드 마크가 제 크기로 그려진다', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            GoogleLogo(size: 24),
            GitHubMark(size: 24, color: Colors.black),
          ],
        ),
      ),
    );
    expect(tester.getSize(find.byType(GoogleLogo)), const Size(24, 24));
    expect(tester.getSize(find.byType(GitHubMark)), const Size(24, 24));
  });
}
