import 'novel_download_text.dart';

enum BookMode { novel, series }

class InfoRow {
  final String label;
  final String value;

  const InfoRow(this.label, this.value);
}

class DownloadNovel {
  final String id;
  final String title;
  final String description;
  final String content;
  final String userName;
  final String userId;
  final String coverUrl;
  final List<String> tags;
  final String language;
  final int characterCount;
  final String createDate;
  final String uploadDate;
  final String seriesNavTitle;
  final String seriesId;
  final Map<String, String> uploadedImages;

  const DownloadNovel({
    required this.id,
    required this.title,
    required this.description,
    required this.content,
    required this.userName,
    required this.userId,
    required this.coverUrl,
    required this.tags,
    required this.language,
    required this.characterCount,
    required this.createDate,
    required this.uploadDate,
    this.seriesNavTitle = '',
    this.seriesId = '',
    this.uploadedImages = const {},
  });
}

class DownloadChapter {
  final DownloadNovel novel;
  final String displayTitle;
  final bool showAuthorLine;

  const DownloadChapter({
    required this.novel,
    required this.displayTitle,
    required this.showAuthorLine,
  });
}

class DownloadBook {
  final BookMode mode;
  final String workId;
  final String seriesId;
  final String title;
  final String authorName;
  final String authorId;
  final String description;
  final List<String> tags;
  final String language;
  final String coverUrl;
  final String sourceUrl;
  final String seriesTitle;
  final String createdDate;
  final String updatedDate;
  final int characterCount;
  final List<InfoRow> infoExtraRows;
  final List<DownloadChapter> chapters;
  final List<String> failedChapters;

  const DownloadBook({
    required this.mode,
    this.workId = '',
    this.seriesId = '',
    required this.title,
    this.authorName = '',
    this.authorId = '',
    this.description = '',
    this.tags = const [],
    this.language = 'ja',
    this.coverUrl = '',
    this.sourceUrl = '',
    this.seriesTitle = '',
    this.createdDate = '',
    this.updatedDate = '',
    this.characterCount = 0,
    this.infoExtraRows = const [],
    required this.chapters,
    this.failedChapters = const [],
  });
}

const String untitledBook = '未命名';

class BookFactory {
  static DownloadBook buildSingleBook(DownloadNovel novel) {
    final title = novel.title.trim().isEmpty
        ? untitledBook
        : novel.title.trim();
    return DownloadBook(
      mode: BookMode.novel,
      workId: novel.id,
      title: title,
      authorName: novel.userName,
      authorId: novel.userId,
      description: novel.description,
      tags: novel.tags,
      language: novel.language.trim().isEmpty ? 'ja' : novel.language,
      coverUrl: novel.coverUrl,
      sourceUrl: 'https://www.pixiv.net/novel/show.php?id=${novel.id}',
      seriesTitle: novel.seriesNavTitle,
      createdDate: novel.createDate,
      updatedDate: novel.uploadDate,
      characterCount: novel.characterCount,
      chapters: [
        DownloadChapter(
          novel: novel,
          displayTitle: title,
          showAuthorLine: false,
        ),
      ],
    );
  }

  static DownloadBook buildSeriesBook({
    required String seriesId,
    required String seriesTitle,
    required String description,
    required String authorName,
    required String authorId,
    required List<DownloadNovel> novels,
    List<int>? chapterNumbers,
    int? totalChapterCount,
    List<String> failedChapters = const [],
    String createdDate = '',
    String updatedDate = '',
    String? coverUrl,
    List<String> metaTags = const [],
  }) {
    final authors = novels
        .map((e) => e.userName)
        .where((e) => e.trim().isNotEmpty)
        .toSet()
        .toList();
    final resolvedAuthor = authorName.trim().isNotEmpty
        ? authorName
        : authors.length == 1
        ? authors.first
        : authors.length > 1
        ? '多位作者'
        : '';
    final tagList = <String>[];
    void addTags(Iterable<String> tags) {
      for (final t in tags) {
        if (t.trim().isNotEmpty && !tagList.contains(t)) tagList.add(t);
      }
    }

    addTags(metaTags);
    for (final n in novels) {
      addTags(n.tags);
    }
    final totalChars = novels.fold<int>(0, (sum, n) => sum + n.characterCount);
    final first = novels.isEmpty ? null : novels.first;
    final last = novels.isEmpty ? null : novels.last;
    final resolvedTotal =
        totalChapterCount ?? (novels.length + failedChapters.length);
    return DownloadBook(
      mode: BookMode.series,
      seriesId: seriesId,
      title: seriesTitle.trim().isEmpty ? untitledBook : seriesTitle.trim(),
      authorName: resolvedAuthor,
      authorId: authorId,
      description: description,
      tags: tagList.take(30).toList(),
      language: first == null || first.language.trim().isEmpty
          ? 'ja'
          : first.language,
      coverUrl: (coverUrl ?? '').trim().isNotEmpty
          ? coverUrl!
          : (first?.coverUrl ?? ''),
      sourceUrl: 'https://www.pixiv.net/novel/series/$seriesId',
      seriesTitle: seriesTitle,
      createdDate: createdDate.trim().isNotEmpty
          ? createdDate
          : (first?.createDate ?? ''),
      updatedDate: updatedDate.trim().isNotEmpty
          ? updatedDate
          : (last?.uploadDate ?? ''),
      characterCount: totalChars,
      infoExtraRows: [
        InfoRow(
          '篇数',
          failedChapters.isEmpty
              ? resolvedTotal.toString()
              : '${novels.length} / $resolvedTotal',
        ),
      ],
      chapters: [
        for (var i = 0; i < novels.length; i++)
          DownloadChapter(
            novel: novels[i],
            displayTitle: mergedChapterTitle(
              novels[i].title,
              chapterNumbers != null && i < chapterNumbers.length
                  ? chapterNumbers[i]
                  : i + 1,
            ),
            showAuthorLine: true,
          ),
      ],
      failedChapters: List.unmodifiable(failedChapters),
    );
  }
}

class BookInfo {
  static final RegExp _datePrefix = RegExp(r'^\d{4}-\d{2}-\d{2}');
  static final RegExp _dateTime = RegExp(
    r'^(\d{4}-\d{2}-\d{2})[T ](\d{2}:\d{2})',
  );

  static String formatDate(String? input) {
    final str = input ?? '';
    final m = _dateTime.firstMatch(str);
    if (m == null) return str;
    return '${m.group(1)} ${m.group(2)}';
  }

  static List<InfoRow> collectRows(DownloadBook book) {
    final rows = <InfoRow>[];
    if (book.mode == BookMode.novel) {
      if (book.workId.isNotEmpty) rows.add(InfoRow('作品 ID', book.workId));
      if (book.authorId.isNotEmpty) rows.add(InfoRow('作者 ID', book.authorId));
      if (book.seriesTitle.isNotEmpty)
        rows.add(InfoRow('所属合集', book.seriesTitle));
    } else {
      if (book.seriesId.isNotEmpty) rows.add(InfoRow('合集 ID', book.seriesId));
      if (book.authorId.isNotEmpty) rows.add(InfoRow('作者 ID', book.authorId));
    }
    rows.addAll(book.infoExtraRows);
    if (book.characterCount > 0)
      rows.add(InfoRow('字数', book.characterCount.toString()));
    if (book.tags.isNotEmpty) rows.add(InfoRow('标签', book.tags.join(', ')));
    if (_datePrefix.hasMatch(book.createdDate))
      rows.add(InfoRow('发布于', formatDate(book.createdDate)));
    if (_datePrefix.hasMatch(book.updatedDate))
      rows.add(InfoRow('更新于', formatDate(book.updatedDate)));
    return rows;
  }

  static String buildInfoText(DownloadBook book) {
    final lines = <String>[];
    lines.add('【作品信息】');
    lines.add('标题：${book.title.trim().isEmpty ? untitledBook : book.title}');
    if (book.authorName.trim().isNotEmpty) lines.add('作者：${book.authorName}');
    for (final row in collectRows(book)) {
      lines.add('${row.label}：${row.value}');
    }
    final desc = plainDescription(book.description);
    if (desc.isNotEmpty) {
      lines.add('');
      lines.add('【简介】');
      lines.add(desc);
    }
    if (book.sourceUrl.isNotEmpty) {
      lines.add('');
      lines.add('在 pixiv 打开：${book.sourceUrl}');
    }
    return lines.join('\n');
  }

  static String buildTxt(DownloadBook book) {
    final body = book.mode == BookMode.novel
        ? cleanNovelText(
            book.chapters.isEmpty ? '' : book.chapters.first.novel.content,
          )
        : buildMergedTxt(book.chapters);
    return '${buildInfoText(book)}\n\n\n$body\n';
  }
}
