import 'dart:convert';
import 'dart:typed_data';

String escapeXml(String? input) {
  final str = input ?? '';
  final sb = StringBuffer();
  for (final r in str.runes) {
    switch (r) {
      case 0x26:
        sb.write('&amp;');
        break;
      case 0x3C:
        sb.write('&lt;');
        break;
      case 0x3E:
        sb.write('&gt;');
        break;
      case 0x22:
        sb.write('&quot;');
        break;
      case 0x27:
        sb.write('&apos;');
        break;
      default:
        sb.writeCharCode(r);
    }
  }
  return sb.toString();
}

String decodeHtmlEntities(String input) {
  var t = input
      .replaceAll(RegExp(r'&nbsp;', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'&lt;', caseSensitive: false), '<')
      .replaceAll(RegExp(r'&gt;', caseSensitive: false), '>')
      .replaceAll(RegExp(r'&quot;', caseSensitive: false), '"')
      .replaceAll(RegExp(r'&#0*39;|&apos;', caseSensitive: false), "'");
  t = t.replaceAllMapped(RegExp(r'&#x([0-9a-f]+);', caseSensitive: false), (m) {
    final code = int.tryParse(m.group(1)!, radix: 16);
    if (code != null && code > 0 && code <= 0x10ffff) {
      return String.fromCharCode(code);
    }
    return m.group(0)!;
  });
  t = t.replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
    final code = int.tryParse(m.group(1)!);
    if (code != null && code > 0 && code <= 0x10ffff) {
      return String.fromCharCode(code);
    }
    return m.group(0)!;
  });
  return t.replaceAll(RegExp(r'&amp;', caseSensitive: false), '&');
}

final RegExp _brTag = RegExp(r'<br\s*/?>', caseSensitive: false);
final RegExp _blockCloseOpen = RegExp(
  r'</(?:p|div)>\s*<(?:p|div)[^>]*>',
  caseSensitive: false,
);
final RegExp _anyTag = RegExp(r'<[^>]*>');
final RegExp _spacesBeforeNewline = RegExp(r'[ \t]+\n');
final RegExp _manyNewlines = RegExp(r'\n{3,}');

String plainDescription(String? input) {
  var t = input ?? '';
  t = t.replaceAll(_brTag, '\n');
  t = t.replaceAll(_blockCloseOpen, '\n\n');
  t = t.replaceAll(_anyTag, '');
  t = decodeHtmlEntities(t);
  t = t.replaceAll(_brTag, '\n');
  t = t.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  t = t.replaceAll(_spacesBeforeNewline, '\n');
  t = t.replaceAll(_manyNewlines, '\n\n');
  return t.trim();
}

enum NovelTokenType { text, chapterTitle, newPage, ruby, image }

enum NovelImageKind { pixiv, upload }

class NovelImageRef {
  final NovelImageKind kind;
  final String id;
  final int page;

  const NovelImageRef({required this.kind, required this.id, this.page = 1});

  String get key =>
      kind == NovelImageKind.pixiv ? 'p:$id:$page' : 'u:$id';

  String fileNameBase(String novelId) => kind == NovelImageKind.pixiv
      ? 'p${sanitizeToken(id)}_$page'
      : 'u${sanitizeToken(novelId)}_${sanitizeToken(id)}';
}

class NovelToken {
  final NovelTokenType type;
  final String value;
  final String? second;
  final NovelImageRef? imageRef;
  final String raw;

  const NovelToken({
    required this.type,
    this.value = '',
    this.second,
    this.imageRef,
    this.raw = '',
  });
}

final RegExp _tokenRegex = RegExp(
  r'\[chapter:([^\]]*)]|\[newpage]|\[pixivimage:(\d+)(?:-(\d+))?]|\[uploadedimage:([^\]]+?)]|\[\[rb:([^\]]+?)\s*(?:>|&gt;)\s*([^\]]+?)]]',
);

List<NovelToken> tokenizeNovel(String? content) {
  final src = content ?? '';
  final tokens = <NovelToken>[];
  var last = 0;
  for (final m in _tokenRegex.allMatches(src)) {
    if (m.start > last) {
      tokens.add(NovelToken(type: NovelTokenType.text, value: src.substring(last, m.start)));
    }
    final raw = m.group(0)!;
    final g = [for (var i = 0; i <= m.groupCount; i++) m.group(i) ?? ''];
    if (raw.startsWith('[chapter:')) {
      tokens.add(NovelToken(
        type: NovelTokenType.chapterTitle,
        value: g[1].trim(),
        raw: raw,
      ));
    } else if (raw == '[newpage]') {
      tokens.add(NovelToken(type: NovelTokenType.newPage, raw: raw));
    } else if (g[2].isNotEmpty) {
      tokens.add(NovelToken(
        type: NovelTokenType.image,
        imageRef: NovelImageRef(
          kind: NovelImageKind.pixiv,
          id: g[2],
          page: int.tryParse(g[3]) ?? 1,
        ),
        raw: raw,
      ));
    } else if (g[4].isNotEmpty) {
      tokens.add(NovelToken(
        type: NovelTokenType.image,
        imageRef: NovelImageRef(kind: NovelImageKind.upload, id: g[4].trim()),
        raw: raw,
      ));
    } else if (g[5].isNotEmpty) {
      tokens.add(NovelToken(
        type: NovelTokenType.ruby,
        value: g[5],
        second: g[6],
        raw: raw,
      ));
    }
    last = m.end;
  }
  if (last < src.length) {
    tokens.add(NovelToken(type: NovelTokenType.text, value: src.substring(last)));
  }
  return tokens;
}

final RegExp chapterTitleRegex = RegExp(
  r'(?:第(?:[零一二三四五六七八九十百千〇\d壹貳參肆伍陸柒捌玖拾佰仟]+)[章话話节節集回幕段](?:之[\d]+)?)|第[0-9]+[章回节節集話话幕段]|(?:卷|冊|辑|輯)[\s]?[\d]+|(?:Chapter|Chap|Part|Section|Segment|Book)[.\s]?[\d]+|(?:Ch|Bk)[.\s]?[\d]+|(?:\d+[章回节集節話话幕段])|(?:序章|尾[声聲]|引子|楔子|序[言]?|终章|終章|[正]?番外|彩蛋|花絮|完[结結]|[终终終]回|最[终終](?:[话話回囘]))[\s]?[\d]*[\s]?[\d]*|#\d+',
  caseSensitive: false,
);

String mergedChapterTitle(String? rawTitle, int chapterNumber) {
  var title = (rawTitle ?? '').trim();
  if (!chapterTitleRegex.hasMatch(title)) {
    title = '第$chapterNumber章 $title'.trim();
  }
  return title;
}

String cleanNovelText(String? content) {
  var t = content ?? '';
  t = t.replaceAll(RegExp(r'\[uploadedimage:[^\]]+]'), '');
  t = t.replaceAll('[PARAGRAPH]', '\n');
  t = t.replaceAllMapped(
    RegExp(r'\[\[rb:(.+?)\s*>\s*(.+?)]]'),
    (m) => m.group(1)!,
  );
  t = t.replaceAll('[newpage]', '');
  t = t.replaceAll(RegExp(r'\[pixivimage:\d+(?:-\d+)?]'), '');
  t = t.replaceAllMapped(
    RegExp(r'^\s*\[chapter:(.*?)]\s*', multiLine: true, caseSensitive: false),
    (m) => '${m.group(1)!}\n',
  );
  t = t.replaceAll(RegExp(r'^[ \t　]+', multiLine: true), '');
  t = t.replaceAllMapped(
    RegExp(r'([\r\n\u2028\u2029])(第[零一二三四五六七八九十]{1,3}章)'),
    (m) => '${m.group(1)!}\n${m.group(2)!}',
  );
  t = t.replaceAll(r'\n', '\n');
  t = t.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  t = t.replaceAll(RegExp(r'\n{2,}'), '\n');
  return t.trim();
}

String buildMergedTxt(List<dynamic> chapters) {
  final sb = StringBuffer();
  for (var i = 0; i < chapters.length; i++) {
    final chapter = chapters[i];
    final title = mergedChapterTitle(chapter.novel.title as String?, i + 1);
    if (i == 0) {
      sb.write('$title\n\n');
    } else {
      sb.write('\n\n$title\n\n');
    }
    sb.write(cleanNovelText(chapter.novel.content as String?));
  }
  return sb.toString().replaceAll('[newpage]', '').replaceAll(r'\n', '\n');
}

final RegExp _varRegex = RegExp(r'%([A-Za-z0-9_]+)%');

String renderFilenameTemplate(String template, Map<String, String?> context) {
  return template.replaceAllMapped(_varRegex, (m) => context[m.group(1)] ?? '');
}

String sanitizeFileName(String? name, {String fallback = 'novel'}) {
  var cleaned = (name ?? '')
      .split('')
      .map((c) => r'\/:*?"<>|'.contains(c) || c.codeUnitAt(0) < 0x20 ? '_' : c)
      .join()
      .replaceAll(RegExp(r'[ \t.]+$'), '');
  if (cleaned.length > 180) cleaned = cleaned.substring(0, 180);
  return cleaned.trim().isEmpty ? fallback : cleaned.trim();
}

String sanitizeToken(String s) => s.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');

Uint8List utf8Bytes(String s) => Uint8List.fromList(utf8.encode(s));
