import 'package:flutter_test/flutter_test.dart';

import 'dart:convert';
import 'dart:typed_data';

import 'package:pixez/features/novel/download/novel_download_epub.dart';
import 'package:pixez/features/novel/download/novel_download_export.dart';
import 'package:pixez/features/novel/download/novel_download_models.dart';
import 'package:pixez/features/novel/download/novel_download_service.dart';

DownloadNovel _novel(String id, String title) {
  return DownloadNovel(
    id: id,
    title: title,
    description: '',
    content: '正文 $id',
    userName: '作者',
    userId: '1',
    coverUrl: '',
    tags: const [],
    language: 'zh',
    characterCount: 10,
    createDate: '2026-01-01T00:00:00+08:00',
    uploadDate: '2026-01-01T00:00:00+08:00',
  );
}

void main() {
  test(
    'series book keeps original chapter numbers when chapters are skipped',
    () {
      final book = BookFactory.buildSeriesBook(
        seriesId: '9',
        seriesTitle: '合集',
        description: '',
        authorName: '作者',
        authorId: '1',
        novels: [_novel('1', '开端'), _novel('3', '结局')],
        chapterNumbers: [1, 3],
        totalChapterCount: 3,
        failedChapters: ['第 2 章《第二章》'],
      );
      expect(book.failedChapters, ['第 2 章《第二章》']);
      expect(book.chapters.map((e) => e.displayTitle).toList(), [
        '第1章 开端',
        '第3章 结局',
      ]);
      expect(book.infoExtraRows.first.value, '2 / 3');
    },
  );

  test('ordered concurrent pool preserves order and limits concurrency', () async {
    var running = 0;
    var maxRunning = 0;
    final result = await runOrderedConcurrentPool<int>(5, 2, (index) async {
      running++;
      if (running > maxRunning) maxRunning = running;
      await Future<void>.delayed(Duration(milliseconds: 20 - index * 2));
      running--;
      return index * 10;
    });
    expect(result, [0, 10, 20, 30, 40]);
    expect(maxRunning, 2);
  });

  test('background TXT and EPUB export produce the same content', () async {
    final book = BookFactory.buildSingleBook(_novel('1', '测试小说'));
    final txt = await buildTxtInBackground(book);
    final txtText = utf8.decode(txt);
    expect(txtText, contains('测试小说'));
    expect(txtText, contains('正文 1'));

    final coverBytes = Uint8List.fromList([
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, // PNG signature
    ]);
    final epub = await buildEpubInBackground(book, {
      'p:1:0': EpubImage(
        fileName: 'extra.png',
        mime: 'image/png',
        bytes: Uint8List.fromList([1, 2, 3]),
      ),
    }, EpubImage(fileName: 'cover.png', mime: 'image/png', bytes: coverBytes));
    expect(epub.length, greaterThan(100));
    expect(epub[0], 0x50); // 'P'
    expect(epub[1], 0x4B); // 'K'
  });
}

