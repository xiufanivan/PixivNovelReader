import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';

void main() {
  testWidgets('NovelOnstageMediaQuery freezes offstage builders', (
    tester,
  ) async {
    var onstage = true;
    var width = 400.0;
    var builds = 0;
    late StateSetter setOuterState;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          setOuterState = setState;
          return MediaQuery(
            data: MediaQueryData(size: Size(width, 800)),
            child: TickerMode(
              enabled: onstage,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: NovelOnstageMediaQuery(
                  builder: (context) {
                    builds++;
                    final media = MediaQuery.of(context);
                    return Text('width:${media.size.width}');
                  },
                ),
              ),
            ),
          );
        },
      ),
    );

    expect(builds, 1);
    expect(find.text('width:400.0'), findsOneWidget);

    setOuterState(() => onstage = false);
    await tester.pump();
    expect(builds, 1);

    setOuterState(() => width = 500.0);
    await tester.pump();
    expect(builds, 1);
    expect(find.text('width:400.0'), findsOneWidget);

    setOuterState(() => onstage = true);
    await tester.pump();
    expect(builds, 2);
    expect(find.text('width:500.0'), findsOneWidget);
  });
}
