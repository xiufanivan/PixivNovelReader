import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pixez/features/novel/reader/image_text.dart';

enum ReaderBlockType { text, chapterTitle, jumpUri, image, spacer }

final RegExp _lineBreakPattern = RegExp(r'\r?\n');
final RegExp _leadingWhitespacePattern = RegExp(r'^\s+');
final RegExp _trailingWhitespacePattern = RegExp(r'\s+$');
final RegExp _trailingSpacesPattern = RegExp(r'[ \t]+$');
final RegExp _leadingSpacesPattern = RegExp(r'^[ \t]+');

class ReaderBlock {
  final ReaderBlockType type;
  final String text;
  final String? imageUrl;
  final NovelSpansData? data;
  final List<NovelSpansData> spans;

  const ReaderBlock({
    required this.type,
    this.text = '',
    this.imageUrl,
    this.data,
    this.spans = const [],
  });
}

class NovelPageChunk {
  final int blockIndex;
  final int startOffset;
  final ReaderBlockType type;
  final String text;
  final String? imageUrl;
  final NovelSpansData? data;
  final List<NovelSpansData> spans;

  const NovelPageChunk({
    required this.blockIndex,
    this.startOffset = 0,
    required this.type,
    this.text = '',
    this.imageUrl,
    this.data,
    this.spans = const [],
  });
}

class NovelPage {
  final List<NovelPageChunk> chunks;
  final int startBlockIndex;
  final int endBlockIndex;

  const NovelPage({
    required this.chunks,
    required this.startBlockIndex,
    required this.endBlockIndex,
  });
}

class NovelPaginator {
  static List<ReaderBlock> buildBlocks(List<NovelSpansData> spans) {
    final blocks = <ReaderBlock>[];
    final pending = <NovelSpansData>[];

    void flushParagraph() {
      if (pending.isEmpty) return;
      final normalized = _normalizeParagraph(pending);
      pending.clear();
      if (normalized.isEmpty) return;
      final text = normalized.map((e) => e.text).join();
      if (text.trim().isEmpty) return;
      blocks.add(
        ReaderBlock(
          type: ReaderBlockType.text,
          text: text,
          spans: List.unmodifiable(normalized),
          data: normalized.length == 1 ? normalized.first : null,
        ),
      );
    }

    void addPlainText(String raw) {
      final lines = raw.split(_lineBreakPattern);
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].isNotEmpty) {
          pending.add(NovelSpansData(NovelSpansType.normal, lines[i]));
        }
        if (i != lines.length - 1) flushParagraph();
      }
    }

    for (final data in spans) {
      if (data.type == NovelSpansType.newPage) {
        flushParagraph();
        if (blocks.isNotEmpty && blocks.last.type != ReaderBlockType.spacer) {
          blocks.add(const ReaderBlock(type: ReaderBlockType.spacer));
        }
        continue;
      }
      if (data.type == NovelSpansType.chapterTitle) {
        flushParagraph();
        final title = data.text.trim();
        if (title.isNotEmpty) {
          blocks.add(
            ReaderBlock(
              type: ReaderBlockType.chapterTitle,
              text: title,
              data: data,
            ),
          );
        }
        continue;
      }
      if (data.type == NovelSpansType.uploadedImage) {
        flushParagraph();
        blocks.add(
          ReaderBlock(
            type: ReaderBlockType.image,
            text: data.text,
            imageUrl: data.text,
            data: data,
          ),
        );
        continue;
      }
      if (data.type == NovelSpansType.pixivImage &&
          data is PixivImageSpanData) {
        flushParagraph();
        final images = data.illust.illust.images;
        final url = images.medium ?? images.original ?? images.small;
        blocks.add(
          ReaderBlock(
            type: ReaderBlockType.image,
            text: data.text,
            imageUrl: url,
            data: data,
          ),
        );
        continue;
      }
      if (data.type == NovelSpansType.jumpUri) {
        if (data.text.isNotEmpty) pending.add(data);
        continue;
      }
      if (data.type == NovelSpansType.normal) {
        addPlainText(data.text);
      }
    }
    flushParagraph();
    while (blocks.isNotEmpty && blocks.last.type == ReaderBlockType.spacer) {
      blocks.removeLast();
    }
    return blocks;
  }

  static NovelSpansData _withText(NovelSpansData data, String text) {
    return NovelSpansData(data.type, text, uri: data.uri);
  }

  /// 把一个段落的所有行内片段整理成最终显示内容：
  /// 去掉段落首尾空白，并在开头统一补两个全角空格的段首缩进。
  static List<NovelSpansData> _normalizeParagraph(List<NovelSpansData> source) {
    final list = <NovelSpansData>[];
    for (final span in source) {
      if (span.text.isEmpty) continue;
      list.add(_withText(span, span.text));
    }
    while (list.isNotEmpty) {
      final first = list.first;
      final trimmed = first.text.replaceFirst(_leadingWhitespacePattern, '');
      if (trimmed.isEmpty) {
        list.removeAt(0);
        continue;
      }
      list[0] = _withText(first, trimmed);
      break;
    }
    while (list.isNotEmpty) {
      final last = list.last;
      final trimmed = last.text.replaceFirst(_trailingWhitespacePattern, '');
      if (trimmed.isEmpty) {
        list.removeLast();
        continue;
      }
      list[list.length - 1] = _withText(last, trimmed);
      break;
    }
    if (list.isEmpty) return const [];
    const indent = '\u3000\u3000';
    final first = list.first;
    if (first.type == NovelSpansType.normal) {
      list[0] = _withText(first, '$indent${first.text}');
    } else {
      list.insert(0, const NovelSpansData(NovelSpansType.normal, indent));
    }
    return list;
  }

  static List<NovelSpansData> _sliceSpans(
    List<NovelSpansData> spans,
    int start,
    int end,
    String fallbackText,
  ) {
    final source = spans.isNotEmpty
        ? spans
        : [NovelSpansData(NovelSpansType.normal, fallbackText)];
    final result = <NovelSpansData>[];
    var offset = 0;
    for (final span in source) {
      final length = span.text.length;
      final from = math.max(start, offset);
      final to = math.min(end, offset + length);
      if (from < to) {
        final part = span.text.substring(from - offset, to - offset);
        if (part.isNotEmpty) result.add(_withText(span, part));
      }
      offset += length;
      if (offset >= end) break;
    }
    return List.unmodifiable(result);
  }

  static TextStyle styleFor(
    ReaderBlockType type,
    TextStyle base, {
    required TextStyle chapterStyle,
    required TextStyle jumpStyle,
  }) {
    switch (type) {
      case ReaderBlockType.chapterTitle:
        return chapterStyle;
      case ReaderBlockType.jumpUri:
        return jumpStyle;
      default:
        return base;
    }
  }

  static double measureText(String text, TextStyle style, double width) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: null,
    );
    painter.layout(maxWidth: width);
    final h = painter.height;
    painter.dispose();
    return h;
  }

  static List<double> measureVerticalHeights({
    required List<ReaderBlock> blocks,
    required double width,
    required TextStyle normalStyle,
    required TextStyle chapterStyle,
    required TextStyle jumpStyle,
    required double paragraphSpacing,
    required double imageHeight,
    required double spacerHeight,
  }) {
    final heights = <double>[];
    for (final block in blocks) {
      double h;
      switch (block.type) {
        case ReaderBlockType.spacer:
          h = spacerHeight;
          break;
        case ReaderBlockType.image:
          h = imageHeight + paragraphSpacing;
          break;
        default:
          final style = styleFor(
            block.type,
            normalStyle,
            chapterStyle: chapterStyle,
            jumpStyle: jumpStyle,
          );
          h = measureText(block.text, style, width) + paragraphSpacing + 1.5;
          break;
      }
      heights.add(h);
    }
    return heights;
  }

  static List<NovelPage> paginate({
    required List<ReaderBlock> blocks,
    required double width,
    required double pageHeight,
    required TextStyle normalStyle,
    required TextStyle chapterStyle,
    required TextStyle jumpStyle,
    required double paragraphSpacing,
    required double imageHeight,
    required double spacerHeight,
  }) {
    if (blocks.isEmpty) {
      return const [
        NovelPage(chunks: [], startBlockIndex: 0, endBlockIndex: 0),
      ];
    }
    final safeHeight = math.max(80.0, pageHeight);
    final pages = <NovelPage>[];
    var chunks = <NovelPageChunk>[];
    var used = 0.0;
    var startBlock = 0;
    var lastBlock = 0;

    void commitPage() {
      if (chunks.isEmpty) return;
      pages.add(
        NovelPage(
          chunks: List.unmodifiable(chunks),
          startBlockIndex: startBlock,
          endBlockIndex: lastBlock,
        ),
      );
      chunks = <NovelPageChunk>[];
      used = 0;
    }

    void begin(int blockIndex) {
      if (chunks.isEmpty) startBlock = blockIndex;
      lastBlock = blockIndex;
    }

    for (var i = 0; i < blocks.length; i++) {
      final block = blocks[i];
      if (block.type == ReaderBlockType.spacer) {
        if (chunks.isNotEmpty) {
          final remaining = safeHeight - used;
          if (remaining > spacerHeight) {
            used += math.min(spacerHeight, remaining);
          }
        }
        continue;
      }
      if (block.type == ReaderBlockType.image) {
        final h = math.min(imageHeight, safeHeight);
        if (chunks.isNotEmpty && used + paragraphSpacing + h > safeHeight + 1) {
          commitPage();
        }
        begin(i);
        if (chunks.isNotEmpty) used += paragraphSpacing;
        chunks.add(
          NovelPageChunk(
            blockIndex: i,
            type: block.type,
            text: block.text,
            imageUrl: block.imageUrl,
            data: block.data,
          ),
        );
        used += h;
        continue;
      }
      final style = styleFor(
        block.type,
        normalStyle,
        chapterStyle: chapterStyle,
        jumpStyle: jumpStyle,
      );
      var rest = block.text;
      var isContinuation = false;
      while (rest.isNotEmpty) {
        final gap = chunks.isNotEmpty && !isContinuation
            ? paragraphSpacing
            : 0.0;
        var avail = safeHeight - used - gap;
        if (avail < 24 && chunks.isNotEmpty) {
          commitPage();
          continue;
        }
        if (avail < 24) avail = safeHeight;
        final fullHeight = measureText(rest, style, width);
        if (fullHeight <= avail + 0.5) {
          begin(i);
          if (chunks.isNotEmpty) used += gap;
          final startOffset = block.text.length - rest.length;
          chunks.add(
            NovelPageChunk(
              blockIndex: i,
              startOffset: startOffset,
              type: block.type,
              text: rest,
              data: block.data,
              spans: _sliceSpans(
                block.spans,
                startOffset,
                startOffset + rest.length,
                block.text,
              ),
            ),
          );
          used += fullHeight;
          rest = '';
        } else {
          final split = _splitTextToFit(rest, style, width, avail);
          if (split.$1.isEmpty) {
            if (chunks.isNotEmpty) {
              commitPage();
              continue;
            }
            // Page too small to hold even one character; avoid an infinite loop.
            begin(i);
            final startOffset = block.text.length - rest.length;
            chunks.add(
              NovelPageChunk(
                blockIndex: i,
                startOffset: startOffset,
                type: block.type,
                text: rest,
                data: block.data,
                spans: _sliceSpans(
                  block.spans,
                  startOffset,
                  startOffset + rest.length,
                  block.text,
                ),
              ),
            );
            used = safeHeight;
            rest = '';
          } else {
            begin(i);
            if (chunks.isNotEmpty) used += gap;
            final startOffset = block.text.length - rest.length;
            chunks.add(
              NovelPageChunk(
                blockIndex: i,
                startOffset: startOffset,
                type: block.type,
                text: split.$1,
                data: block.data,
                spans: _sliceSpans(
                  block.spans,
                  startOffset,
                  startOffset + split.$1.length,
                  block.text,
                ),
              ),
            );
            used += measureText(split.$1, style, width);
            rest = split.$2;
            isContinuation = true;
            commitPage();
          }
        }
      }
    }
    commitPage();
    if (pages.isEmpty) {
      pages.add(
        const NovelPage(chunks: [], startBlockIndex: 0, endBlockIndex: 0),
      );
    }
    return pages;
  }

  static bool _isLowSurrogate(int unit) => unit >= 0xDC00 && unit <= 0xDFFF;

  static (String, String) _splitTextToFit(
    String text,
    TextStyle style,
    double width,
    double maxHeight,
  ) {
    if (text.isEmpty) return ('', '');
    var lo = 1;
    var hi = text.length;
    var best = 0;
    while (lo <= hi) {
      final mid = (lo + hi) ~/ 2;
      final h = measureText(text.substring(0, mid), style, width);
      if (h <= maxHeight + 0.5) {
        best = mid;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    if (best <= 0) return ('', text);
    if (best < text.length && _isLowSurrogate(text.codeUnitAt(best))) {
      best--;
    }
    if (best <= 0) return ('', text);

    // 分页按页面高度尽可能填满，不再回退到前文标点。
    // 之前回退到最近标点会在页尾留下几个字的空白，下一页又继续同一段。
    final head = text.substring(0, best).replaceFirst(_trailingSpacesPattern, '');
    final tail = text.substring(best).replaceFirst(_leadingSpacesPattern, '');
    return (head, tail);
  }

  static int blockIndexForProgress(double progress, int blockCount) {
    if (blockCount <= 0) return 0;
    return (progress.clamp(0.0, 1.0) * blockCount).floor().clamp(
      0,
      blockCount - 1,
    );
  }

  static double progressForBlock(int blockIndex, int blockCount) {
    if (blockCount <= 1) return blockIndex <= 0 ? 0 : 1;
    return (blockIndex / (blockCount - 1)).clamp(0.0, 1.0);
  }
}
