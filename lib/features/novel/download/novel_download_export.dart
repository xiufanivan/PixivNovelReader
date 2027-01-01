import 'dart:isolate' show TransferableTypedData;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;

import 'novel_download_epub.dart';
import 'novel_download_models.dart';
import 'novel_download_text.dart';

/// 在后台 Isolate 生成 TXT，避免大合集拼装文本时阻塞界面。
Future<Uint8List> buildTxtInBackground(DownloadBook book) {
  return compute(_buildTxtWorker, _encodeBook(book));
}

/// 在后台 Isolate 生成 EPUB（HTML 渲染 + ZIP 打包），避免阻塞界面。
Future<Uint8List> buildEpubInBackground(
  DownloadBook book,
  Map<String, EpubImage> contentImages,
  EpubImage? coverImage,
) {
  return compute(_buildEpubWorker, <String, dynamic>{
    'book': _encodeBook(book),
    'images': <String, dynamic>{
      for (final entry in contentImages.entries)
        entry.key: _encodeImage(entry.value),
    },
    'cover': coverImage == null ? null : _encodeImage(coverImage),
  });
}

Uint8List _buildTxtWorker(Map<String, dynamic> payload) {
  return utf8Bytes(BookInfo.buildTxt(_decodeBook(payload)));
}

Uint8List _buildEpubWorker(Map<String, dynamic> payload) {
  final book = _decodeBook(Map<String, dynamic>.from(payload['book'] as Map));
  final images = <String, EpubImage>{};
  final rawImages = payload['images'] as Map?;
  if (rawImages != null) {
    for (final entry in rawImages.entries) {
      images[entry.key as String] = _decodeImage(
        Map<String, dynamic>.from(entry.value as Map),
      );
    }
  }
  final rawCover = payload['cover'];
  final cover = rawCover == null
      ? null
      : _decodeImage(Map<String, dynamic>.from(rawCover as Map));
  return EpubBuilder.build(book, images, cover);
}

Map<String, dynamic> _encodeBook(DownloadBook book) {
  return <String, dynamic>{
    'mode': book.mode.name,
    'workId': book.workId,
    'seriesId': book.seriesId,
    'title': book.title,
    'authorName': book.authorName,
    'authorId': book.authorId,
    'description': book.description,
    'tags': book.tags,
    'language': book.language,
    'coverUrl': book.coverUrl,
    'sourceUrl': book.sourceUrl,
    'seriesTitle': book.seriesTitle,
    'createdDate': book.createdDate,
    'updatedDate': book.updatedDate,
    'characterCount': book.characterCount,
    'infoExtraRows': [
      for (final row in book.infoExtraRows)
        <String, dynamic>{'label': row.label, 'value': row.value},
    ],
    'chapters': [
      for (final chapter in book.chapters)
        <String, dynamic>{
          'novel': _encodeNovel(chapter.novel),
          'displayTitle': chapter.displayTitle,
          'showAuthorLine': chapter.showAuthorLine,
        },
    ],
    'failedChapters': book.failedChapters,
  };
}

DownloadBook _decodeBook(Map<String, dynamic> map) {
  final modeName = map['mode']?.toString();
  final mode = BookMode.values.firstWhere(
    (e) => e.name == modeName,
    orElse: () => BookMode.novel,
  );
  return DownloadBook(
    mode: mode,
    workId: map['workId']?.toString() ?? '',
    seriesId: map['seriesId']?.toString() ?? '',
    title: map['title']?.toString() ?? '',
    authorName: map['authorName']?.toString() ?? '',
    authorId: map['authorId']?.toString() ?? '',
    description: map['description']?.toString() ?? '',
    tags: _stringList(map['tags']),
    language: map['language']?.toString() ?? 'ja',
    coverUrl: map['coverUrl']?.toString() ?? '',
    sourceUrl: map['sourceUrl']?.toString() ?? '',
    seriesTitle: map['seriesTitle']?.toString() ?? '',
    createdDate: map['createdDate']?.toString() ?? '',
    updatedDate: map['updatedDate']?.toString() ?? '',
    characterCount: (map['characterCount'] as num?)?.toInt() ?? 0,
    infoExtraRows: [
      for (final row in (map['infoExtraRows'] as List? ?? const []))
        if (row is Map)
          InfoRow(
            row['label']?.toString() ?? '',
            row['value']?.toString() ?? '',
          ),
    ],
    chapters: [
      for (final chapter in (map['chapters'] as List? ?? const []))
        if (chapter is Map)
          DownloadChapter(
            novel: _decodeNovel(
              Map<String, dynamic>.from(chapter['novel'] as Map),
            ),
            displayTitle: chapter['displayTitle']?.toString() ?? '',
            showAuthorLine: chapter['showAuthorLine'] == true,
          ),
    ],
    failedChapters: _stringList(map['failedChapters']),
  );
}

Map<String, dynamic> _encodeNovel(DownloadNovel novel) {
  return <String, dynamic>{
    'id': novel.id,
    'title': novel.title,
    'description': novel.description,
    'content': novel.content,
    'userName': novel.userName,
    'userId': novel.userId,
    'coverUrl': novel.coverUrl,
    'tags': novel.tags,
    'language': novel.language,
    'characterCount': novel.characterCount,
    'createDate': novel.createDate,
    'uploadDate': novel.uploadDate,
    'seriesNavTitle': novel.seriesNavTitle,
    'seriesId': novel.seriesId,
    'uploadedImages': novel.uploadedImages,
  };
}

DownloadNovel _decodeNovel(Map<String, dynamic> map) {
  final rawUploaded = map['uploadedImages'];
  final uploaded = <String, String>{};
  if (rawUploaded is Map) {
    for (final entry in rawUploaded.entries) {
      uploaded[entry.key.toString()] = entry.value?.toString() ?? '';
    }
  }
  return DownloadNovel(
    id: map['id']?.toString() ?? '',
    title: map['title']?.toString() ?? '',
    description: map['description']?.toString() ?? '',
    content: map['content']?.toString() ?? '',
    userName: map['userName']?.toString() ?? '',
    userId: map['userId']?.toString() ?? '',
    coverUrl: map['coverUrl']?.toString() ?? '',
    tags: _stringList(map['tags']),
    language: map['language']?.toString() ?? 'ja',
    characterCount: (map['characterCount'] as num?)?.toInt() ?? 0,
    createDate: map['createDate']?.toString() ?? '',
    uploadDate: map['uploadDate']?.toString() ?? '',
    seriesNavTitle: map['seriesNavTitle']?.toString() ?? '',
    seriesId: map['seriesId']?.toString() ?? '',
    uploadedImages: uploaded,
  );
}

Map<String, dynamic> _encodeImage(EpubImage image) {
  return <String, dynamic>{
    'fileName': image.fileName,
    'mime': image.mime,
    // 用可转移字节对象跨 Isolate 传递，避免 compute 复制整批插图数据。
    'bytes': TransferableTypedData.fromList([image.bytes]),
  };
}

EpubImage _decodeImage(Map<String, dynamic> map) {
  final raw = map['bytes'];
  final bytes = raw is TransferableTypedData
      ? raw.materialize().asUint8List()
      : raw is Uint8List
      ? raw
      : raw is List<int>
      ? Uint8List.fromList(raw)
      : Uint8List(0);
  return EpubImage(
    fileName: map['fileName']?.toString() ?? '',
    mime: map['mime']?.toString() ?? 'application/octet-stream',
    bytes: bytes,
  );
}

List<String> _stringList(Object? raw) {
  if (raw is! List) return const [];
  return [for (final item in raw) item?.toString() ?? ''];
}
