import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/features/novel/reader/novel_reader_blocks.dart';
import 'package:pixez/features/novel/reader/novel_search_page.dart';

void main() {
  testWidgets('search lists matches and returns the selected block', (
    tester,
  ) async {
    const blocks = [
      ReaderBlock(type: ReaderBlockType.chapterTitle, text: '第一章'),
      ReaderBlock(type: ReaderBlockType.text, text: '这是一个测试段落，测试搜索。'),
    ];
    NovelSearchResult? result;

    await tester.pumpWidget(
      MaterialApp(
        theme: NovelTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<NovelSearchResult>(
                    MaterialPageRoute(
                      builder: (_) =>
                          const NovelSearchPage(title: '测试', blocks: blocks),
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
    await tester.enterText(find.byType(TextField), '测试');
    await tester.pump();
    expect(find.text('搜索中…'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 220));
    await tester.pump();

    expect(find.text('共 2 处结果'), findsOneWidget);
    await tester.tap(find.textContaining('这是一个测试段落', findRichText: true).first);
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.blockIndex, 1);
    expect(result!.start, 4);
    expect(result!.end, 6);
  });

  testWidgets('search reports truncated result count at the hit cap', (
    tester,
  ) async {
    final blocks = [
      ReaderBlock(
        type: ReaderBlockType.text,
        text: List.filled(205, '词').join(),
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        theme: NovelTheme.light,
        home: NovelSearchPage(title: '长文', blocks: blocks),
      ),
    );
    await tester.enterText(find.byType(TextField), '词');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    await tester.pump();

    expect(find.text('已显示前 200 处结果'), findsOneWidget);
  });
}
