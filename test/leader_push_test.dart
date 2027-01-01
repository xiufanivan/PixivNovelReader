import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/app/leader.dart';

void main() {
  testWidgets('Leader.push does not wrap the target page with a Scaffold', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () {
                  Leader.push(
                    context,
                    Scaffold(
                      key: const ValueKey('target-page'),
                      body: const Text('target'),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('target-page')), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
  });
}
