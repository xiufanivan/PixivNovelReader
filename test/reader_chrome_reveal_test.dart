import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/features/novel/reader/novel_viewer.dart';

void main() {
  testWidgets('reader chrome animates both showing and hiding', (tester) async {
    var visible = false;
    late StateSetter setVisible;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            setVisible = setState;
            return Center(
              child: ReaderChromeReveal(
                visible: visible,
                hiddenOffset: const Offset(0, -0.2),
                child: const SizedBox(
                  key: ValueKey('reader-bar'),
                  width: 100,
                  height: 40,
                ),
              ),
            );
          },
        ),
      ),
    );

    double currentOpacity() {
      final opacity = tester.widget<Opacity>(
        find.descendant(
          of: find.byType(ReaderChromeReveal),
          matching: find.byType(Opacity),
        ),
      );
      return opacity.opacity;
    }

    expect(currentOpacity(), 0);

    setVisible(() => visible = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final showing = currentOpacity();
    expect(showing, greaterThan(0.0));
    expect(showing, lessThan(1.0));
    await tester.pumpAndSettle();
    expect(currentOpacity(), 1);

    setVisible(() => visible = false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final hiding = currentOpacity();
    expect(hiding, greaterThan(0.0));
    expect(hiding, lessThan(1.0));
    await tester.pumpAndSettle();
    expect(currentOpacity(), 0);
  });
}
