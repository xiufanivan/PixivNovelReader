import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/features/novel/reader/novel_reader_blocks.dart';

void main() {
  test('split chunks keep their offsets in the paragraph', () {
    final text = List.generate(
      240,
      (i) => String.fromCharCode(0x4e00 + i % 80),
    ).join();
    final blocks = [ReaderBlock(type: ReaderBlockType.text, text: text)];
    const style = TextStyle(fontSize: 16, height: 1.5);
    final pages = NovelPaginator.paginate(
      blocks: blocks,
      width: 120,
      pageHeight: 90,
      normalStyle: style,
      chapterStyle: style,
      jumpStyle: style,
      paragraphSpacing: 4,
      imageHeight: 60,
      spacerHeight: 10,
    );
    final chunks = pages.expand((page) => page.chunks).toList();
    expect(chunks.length, greaterThan(1));
    var offset = 0;
    for (final chunk in chunks) {
      expect(chunk.startOffset, offset);
      expect(
        text.substring(
          chunk.startOffset,
          chunk.startOffset + chunk.text.length,
        ),
        chunk.text,
      );
      offset += chunk.text.length;
    }
    expect(offset, text.length);
  });
}
