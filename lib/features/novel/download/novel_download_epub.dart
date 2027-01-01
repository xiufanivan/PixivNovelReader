import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'novel_download_models.dart';
import 'novel_download_text.dart';
class EpubImage {
  final String fileName;
  final String mime;
  final Uint8List bytes;

  const EpubImage({required this.fileName, required this.mime, required this.bytes});
}

String imageRefKey(NovelImageRef ref, String novelId) =>
    ref.kind == NovelImageKind.pixiv ? 'p:${ref.id}:${ref.page}' : 'u:$novelId:${ref.id}';

class _TocChild {
  final String title;
  final String href;
  _TocChild(this.title, this.href);
}

class _TocItem {
  final String title;
  final String href;
  final List<_TocChild> children;
  _TocItem(this.title, this.href, [this.children = const []]);
}

class _Section {
  final String id;
  final String href;
  final String xhtml;
  _Section(this.id, this.href, this.xhtml);
}

class _RenderedBody {
  final String html;
  final List<_TocChild> tocChildren;
  _RenderedBody(this.html, this.tocChildren);
}

class EpubBuilder {
  static const String _containerXml = '''<?xml version="1.0" encoding="UTF-8"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
  <rootfiles>
    <rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/>
  </rootfiles>
</container>
''';

  static const String _epubCss = '''@charset "UTF-8";
html, body { margin: 0; padding: 0; }
body { line-height: 1.8; padding: 1em 1.2em; text-align: justify; word-wrap: break-word; }
h1, h2 { line-height: 1.4; font-weight: bold; }
h1.chapter-title { font-size: 1.5em; margin: 1.2em 0 0.4em; text-align: center; }
.chapter-author { text-align: center; font-size: 0.9em; color: #666; margin: 0 0 1.6em; }
h2.chapter-subtitle { font-size: 1.3em; margin: 1.6em 0 0.9em; padding-bottom: 0.35em; border-bottom: 1px solid #d8d8d8; }
.illust { margin: 1em 0; text-align: center; }
.illust img { max-width: 100%; height: auto; }
.missing-image { color: #999; font-size: 0.9em; text-align: center; }
hr.pagebreak { border: none; border-top: 1px solid #d0d0d0; margin: 1.5em auto; width: 40%; }
ruby rt { font-size: 0.6em; }
.cover-page { margin: 0; padding: 0; text-align: center; }
.cover-page .cover { margin: 0; padding: 0; text-align: center; }
.cover-page img { max-width: 100%; max-height: 100%; height: auto; }
.info-page .book-title { font-size: 1.8em; text-align: center; margin: 1.2em 0 0.3em; }
.book-author { text-align: center; font-size: 1.1em; color: #444; margin: 0.2em 0 1.5em; }
table.meta { width: 100%; font-size: 0.9em; border-collapse: collapse; border-top: 1px solid #e0e0e0; border-bottom: 1px solid #e0e0e0; margin: 1em 0; }
table.meta th { text-align: left; color: #666; white-space: nowrap; vertical-align: top; padding: 0.25em 0.8em 0.25em 0; font-weight: bold; }
table.meta td { vertical-align: top; padding: 0.25em 0; word-break: break-word; }
h2.section-title { font-size: 1.15em; margin: 1.4em 0 0.6em; border-left: 4px solid #4a90d9; padding-left: 0.5em; }
.description { line-height: 1.7; }
.source-link { margin-top: 1.5em; font-size: 0.9em; word-break: break-all; }
.source-link a { color: #2e6db4; }
.empty-note { color: #999; text-align: center; }
''';

  static String _uuid() {
    final rnd = Random.secure();
    String hex(int n) => List.generate(n, (_) => rnd.nextInt(16).toRadixString(16)).join();
    return '${hex(8)}-${hex(4)}-4${hex(3)}-a${hex(3)}-${hex(12)}';
  }

  static String _normalizeLanguage(String? lang) {
    final l = lang ?? '';
    return RegExp(r'^[A-Za-z]{2,3}(-[A-Za-z0-9]{2,8})*$').hasMatch(l) ? l : 'ja';
  }

  static Uint8List build(
    DownloadBook book,
    Map<String, EpubImage> contentImages,
    EpubImage? coverImage, {
    void Function(double)? onProgress,
  }) {
    if (book.chapters.isEmpty) {
      throw ArgumentError('没有可导出的章节');
    }
    final lang = _normalizeLanguage(book.language);
    final sections = <_Section>[];
    final toc = <_TocItem>[_TocItem('作品信息', 'text/info.xhtml')];

    for (var idx = 0; idx < book.chapters.length; idx++) {
      final chapter = book.chapters[idx];
      final chapterNo = idx + 1;
      final fileBase = 'chapter-$chapterNo';
      final href = 'text/$fileBase.xhtml';
      final tokens = tokenizeNovel(chapter.novel.content);
      final rendered = _renderChapterBody(
        tokens: tokens,
        chapterNo: chapterNo,
        fileBase: fileBase,
        resolveImage: (ref) => contentImages[imageRefKey(ref, chapter.novel.id)],
      );
      final displayTitle = chapter.displayTitle.trim().isEmpty
          ? (chapter.novel.title.trim().isEmpty ? untitledBook : chapter.novel.title)
          : chapter.displayTitle;
      final body = StringBuffer()
        ..write('<h1 class="chapter-title">${escapeXml(displayTitle)}</h1>\n');
      if (chapter.showAuthorLine) {
        body.write('<p class="chapter-author">作者: ${escapeXml(chapter.novel.userName)} (ID: ${escapeXml(chapter.novel.userId)})</p>\n');
      }
      body.write(rendered.html.trim().isEmpty ? '<p class="empty-note">—</p>' : rendered.html);
      final xhtml = _xhtmlDoc(
        displayTitle,
        '',
        '<div class="chapter">\n$body\n</div>',
        lang,
        '../css/style.css',
      );
      sections.add(_Section('chapter-$chapterNo', href, xhtml));
      toc.add(_TocItem(displayTitle, href, rendered.tocChildren));
    }

    final uid = 'urn:uuid:${_uuid()}';
    final now = DateTime.now().toUtc();
    final modified = '${now.toIso8601String().split('.').first}Z';
    final coverXhtml = coverImage == null ? null : _buildCoverXhtml(coverImage, lang);
    final infoXhtml = _buildInfoXhtml(book, lang);
    final navXhtml = _buildNavXhtml(toc, lang, coverImage != null);
    final ncxXml = _buildTocNcx(toc, book, uid, lang);
    final opfXml = _buildOpf(book, uid, modified, lang, sections, contentImages, coverImage);

    final archive = Archive();
    void addText(String name, String text, {bool stored = false}) {
      final bytes = Uint8List.fromList(utf8.encode(text));
      archive.addFile(stored
          ? ArchiveFile.noCompress(name, bytes.length, bytes)
          : ArchiveFile.bytes(name, bytes));
    }

    void addImage(String name, EpubImage image) {
      archive.addFile(ArchiveFile.noCompress(name, image.bytes.length, image.bytes));
    }

    addText('mimetype', 'application/epub+zip', stored: true);
    addText('META-INF/container.xml', _containerXml);
    addText('OEBPS/content.opf', opfXml);
    addText('OEBPS/nav.xhtml', navXhtml);
    addText('OEBPS/toc.ncx', ncxXml);
    addText('OEBPS/css/style.css', _epubCss);
    if (coverXhtml != null) addText('OEBPS/text/cover.xhtml', coverXhtml);
    addText('OEBPS/text/info.xhtml', infoXhtml);
    for (final s in sections) {
      addText('OEBPS/${s.href}', s.xhtml);
    }
    if (coverImage != null) addImage('OEBPS/images/${coverImage.fileName}', coverImage);
    for (final img in contentImages.values) {
      addImage('OEBPS/images/${img.fileName}', img);
    }
    onProgress?.call(0.95);
    final encoded = ZipEncoder().encode(archive);
    onProgress?.call(1.0);
    return Uint8List.fromList(encoded);
  }

  static _RenderedBody _renderChapterBody({
    required List<NovelToken> tokens,
    required int chapterNo,
    required String fileBase,
    required EpubImage? Function(NovelImageRef ref) resolveImage,
  }) {
    final sb = StringBuffer();
    var skipOneNewline = true;
    var subIndex = 0;
    final tocChildren = <_TocChild>[];

    void trimBreaks() {
      var s = sb.toString();
      final re = RegExp(r'(?:<br/>)+$');
      while (true) {
        final next = s.replaceFirst(re, '');
        if (next.length == s.length) break;
        s = next;
      }
      if (s.length != sb.length) {
        sb.clear();
        sb.write(s);
      }
    }

    for (final node in tokens) {
      switch (node.type) {
        case NovelTokenType.text:
          var text = node.value;
          if (skipOneNewline) {
            text = text.replaceFirst(RegExp(r'^[ \t]*\r?\n'), '');
            skipOneNewline = false;
          }
          sb.write(escapeXml(text).replaceAll(RegExp(r'\r\n|\r|\n'), '<br/>'));
          break;
        case NovelTokenType.chapterTitle:
          trimBreaks();
          subIndex++;
          final anchor = 'ch-$chapterNo-$subIndex';
          final title = node.value;
          sb.write('<h2 id="$anchor" class="chapter-subtitle">${escapeXml(title)}</h2>');
          if (title.trim().isNotEmpty) {
            tocChildren.add(_TocChild(title, 'text/$fileBase.xhtml#$anchor'));
          }
          skipOneNewline = true;
          break;
        case NovelTokenType.newPage:
          trimBreaks();
          if (!sb.toString().endsWith('<hr class="pagebreak"/>')) {
            sb.write('<hr class="pagebreak"/>');
          }
          skipOneNewline = true;
          break;
        case NovelTokenType.ruby:
          sb.write('<ruby>${escapeXml(node.value)}<rt>${escapeXml(node.second)}</rt></ruby>');
          break;
        case NovelTokenType.image:
          final ref = node.imageRef!;
          final img = resolveImage(ref);
          if (img != null) {
            sb.write('<div class="illust"><img src="../images/${escapeXml(img.fileName)}" alt="插图"/></div>');
          } else {
            sb.write('<p class="missing-image">${escapeXml(node.raw)}</p>');
          }
          break;
      }
    }
    trimBreaks();
    return _RenderedBody(sb.toString(), tocChildren);
  }

  static String _xhtmlDoc(String title, String bodyClass, String bodyContent, String lang, String cssHref) {
    final l = escapeXml(lang);
    final cls = bodyClass.trim().isEmpty ? '' : ' class="$bodyClass"';
    return '''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE html>
<html xmlns="http://www.w3.org/1999/xhtml" xml:lang="$l" lang="$l">
<head>
<meta charset="UTF-8"/>
<title>${escapeXml(title)}</title>
<link rel="stylesheet" type="text/css" href="$cssHref"/>
</head>
<body$cls>
$bodyContent
</body>
</html>
''';
  }

  static String _buildCoverXhtml(EpubImage cover, String lang) {
    final body = '<div class="cover"><img src="../images/${escapeXml(cover.fileName)}" alt="封面"/></div>';
    return _xhtmlDoc('封面', 'cover-page', body, lang, '../css/style.css');
  }

  static String _buildInfoXhtml(DownloadBook book, String lang) {
    final rows = BookInfo.collectRows(book);
    final table = rows.isEmpty
        ? ''
        : '<table class="meta">\n${rows.map((row) => '<tr><th>${escapeXml(row.label)}</th><td>${escapeXml(row.value)}</td></tr>').join('\n')}\n</table>';
    final descText = plainDescription(book.description);
    final descHtml = descText.isEmpty
        ? ''
        : '<h2 class="section-title">简介</h2>\n<p class="description">${escapeXml(descText).replaceAll(RegExp(r'\r\n|\r|\n'), '<br/>')}</p>';
    final source = book.sourceUrl.isEmpty
        ? ''
        : '<p class="source-link"><a href="${escapeXml(book.sourceUrl)}">在 pixiv 打开</a></p>';
    final title = book.title.trim().isEmpty ? untitledBook : book.title;
    final inner = '<div class="info-page">\n'
        '<h1 class="book-title">${escapeXml(title)}</h1>\n'
        '${book.authorName.trim().isNotEmpty ? '<p class="book-author">${escapeXml(book.authorName)}</p>\n' : ''}'
        '$table\n$descHtml\n$source\n</div>';
    return _xhtmlDoc(title, '', inner, lang, '../css/style.css');
  }

  static String _renderTocList(List<_TocItem> items) {
    final sb = StringBuffer('<ol>');
    for (final it in items) {
      sb.write('<li><a href="${escapeXml(it.href)}">${escapeXml(it.title)}</a>');
      if (it.children.isNotEmpty) {
        sb.write('<ol>');
        for (final c in it.children) {
          sb.write('<li><a href="${escapeXml(c.href)}">${escapeXml(c.title)}</a></li>');
        }
        sb.write('</ol>');
      }
      sb.write('</li>');
    }
    sb.write('</ol>');
    return sb.toString();
  }

  static String _buildNavXhtml(List<_TocItem> toc, String lang, bool hasCover) {
    final l = escapeXml(lang);
    final landmarks = <String>[];
    if (hasCover) landmarks.add('<li><a epub:type="cover" href="text/cover.xhtml">封面</a></li>');
    final bodyHref = toc.length > 1 ? toc[1].href : toc.first.href;
    landmarks.add('<li><a epub:type="bodymatter" href="${escapeXml(bodyHref)}">正文</a></li>');
    return '''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE html>
<html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops" xml:lang="$l" lang="$l">
<head>
<meta charset="UTF-8"/>
<title>目录</title>
<link rel="stylesheet" type="text/css" href="css/style.css"/>
</head>
<body>
<nav epub:type="toc" id="toc">
<h1>目录</h1>
${_renderTocList(toc)}
</nav>
<nav epub:type="landmarks" id="landmarks" hidden="hidden">
<h2>目录</h2>
<ol>
${landmarks.join('\n')}
</ol>
</nav>
</body>
</html>
''';
  }

  static String _buildTocNcx(List<_TocItem> toc, DownloadBook book, String uid, String lang) {
    var order = 0;
    final sb = StringBuffer();
    for (final it in toc) {
      order++;
      final myId = order;
      sb.write('<navPoint id="navPoint-$myId" playOrder="$myId"><navLabel><text>${escapeXml(it.title)}</text></navLabel><content src="${escapeXml(it.href)}"/>');
      for (final c in it.children) {
        order++;
        final cid = order;
        sb.write('<navPoint id="navPoint-$cid" playOrder="$cid"><navLabel><text>${escapeXml(c.title)}</text></navLabel><content src="${escapeXml(c.href)}"/></navPoint>');
      }
      sb.write('</navPoint>\n');
    }
    final author = book.authorName.trim().isNotEmpty
        ? '<docAuthor><text>${escapeXml(book.authorName)}</text></docAuthor>\n'
        : '';
    return '''<?xml version="1.0" encoding="UTF-8"?>
<ncx xmlns="http://www.daisy.org/z3986/2005/ncx/" version="2005-1" xml:lang="${escapeXml(lang)}">
<head>
<meta name="dtb:uid" content="${escapeXml(uid)}"/>
<meta name="dtb:depth" content="2"/>
<meta name="dtb:totalPageCount" content="0"/>
<meta name="dtb:maxPageNumber" content="0"/>
</head>
<docTitle><text>${escapeXml(book.title)}</text></docTitle>
$author<navMap>
$sb</navMap>
</ncx>
''';
  }

  static String _buildOpf(
    DownloadBook book,
    String uid,
    String modified,
    String lang,
    List<_Section> sections,
    Map<String, EpubImage> images,
    EpubImage? cover,
  ) {
    final manifest = <String>[];
    final spine = <String>[];
    manifest.add('<item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/>');
    manifest.add('<item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/>');
    manifest.add('<item id="css" href="css/style.css" media-type="text/css"/>');
    if (cover != null) {
      manifest.add('<item id="cover-image" href="images/${escapeXml(cover.fileName)}" media-type="${cover.mime}" properties="cover-image"/>');
      manifest.add('<item id="cover-page" href="text/cover.xhtml" media-type="application/xhtml+xml"/>');
      spine.add('<itemref idref="cover-page"/>');
    }
    manifest.add('<item id="info" href="text/info.xhtml" media-type="application/xhtml+xml"/>');
    spine.add('<itemref idref="info"/>');
    for (var i = 0; i < sections.length; i++) {
      final s = sections[i];
      manifest.add('<item id="sec-${i + 1}" href="${s.href}" media-type="application/xhtml+xml"/>');
      spine.add('<itemref idref="sec-${i + 1}"/>');
    }
    var imgIdx = 0;
    for (final img in images.values) {
      if (cover != null && img.fileName == cover.fileName) continue;
      imgIdx++;
      manifest.add('<item id="img-$imgIdx" href="images/${escapeXml(img.fileName)}" media-type="${img.mime}"/>');
    }
    final meta = <String>[];
    meta.add('<dc:identifier id="bookid">${escapeXml(uid)}</dc:identifier>');
    meta.add('<dc:title>${escapeXml(book.title.trim().isEmpty ? untitledBook : book.title)}</dc:title>');
    meta.add('<dc:language>${escapeXml(lang)}</dc:language>');
    if (book.authorName.trim().isNotEmpty) meta.add('<dc:creator>${escapeXml(book.authorName)}</dc:creator>');
    if (book.description.trim().isNotEmpty) {
      final desc = plainDescription(book.description);
      if (desc.isNotEmpty) meta.add('<dc:description>${escapeXml(desc)}</dc:description>');
    }
    for (final tag in book.tags) {
      meta.add('<dc:subject>${escapeXml(tag)}</dc:subject>');
    }
    if (book.sourceUrl.isNotEmpty) meta.add('<dc:source>${escapeXml(book.sourceUrl)}</dc:source>');
    if (RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(book.createdDate)) {
      meta.add('<dc:date>${escapeXml(book.createdDate)}</dc:date>');
    }
    meta.add('<meta property="dcterms:modified">$modified</meta>');
    if (cover != null) meta.add('<meta name="cover" content="cover-image"/>');
    return '''<?xml version="1.0" encoding="UTF-8"?>
<package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="bookid" xml:lang="${escapeXml(lang)}">
<metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
${meta.join('\n')}
</metadata>
<manifest>
${manifest.join('\n')}
</manifest>
<spine toc="ncx">
${spine.join('\n')}
</spine>
</package>
''';
  }
}
