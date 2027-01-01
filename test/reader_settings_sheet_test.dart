import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/features/novel/reader/novel_reader_prefs.dart';
import 'package:pixez/features/novel/reader/novel_reader_theme.dart';
import 'package:pixez/features/novel/reader/reader_settings_sheet.dart';

class _Applied {
  final NovelReaderSettings settings;
  final bool relayout;
  final bool save;

  const _Applied(this.settings, this.relayout, this.save);
}

Widget _host(List<_Applied> calls, {NovelReaderSettings? settings}) {
  return MaterialApp(
    home: Scaffold(
      body: Material(
        color: Colors.transparent,
        child: ReaderSettingsSheet(
          initialSettings: settings ?? const NovelReaderSettings(),
          palette: NovelReaderPalette.white,
          onApply: (next, {relayout = false, save = true}) {
            calls.add(_Applied(next, relayout, save));
          },
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('rapid layout taps coalesce into one relayout', (tester) async {
    final calls = <_Applied>[];
    await tester.pumpWidget(_host(calls));
    final plus = find.byIcon(Icons.add_rounded).first;

    await tester.tap(plus);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(plus);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(plus);
    await tester.pump();

    expect(calls, isEmpty);

    await tester.pump(const Duration(milliseconds: 200));
    expect(calls, hasLength(1));
    expect(calls.single.relayout, isTrue);
    expect(calls.single.save, isTrue);
    expect(calls.single.settings.fontSize, 19);
  });

  testWidgets('closing the sheet flushes a pending relayout', (tester) async {
    final calls = <_Applied>[];
    await tester.pumpWidget(_host(calls));
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pump();

    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    await tester.pump();

    expect(calls, hasLength(1));
    expect(calls.single.relayout, isTrue);
    expect(calls.single.settings.fontSize, 17);
  });
}
