import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show compute;
import 'package:material_ui/material_ui.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/features/novel/reader/novel_reader_blocks.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';

class NovelSearchResult {
  final int blockIndex;
  final int start;
  final int end;

  const NovelSearchResult({
    required this.blockIndex,
    required this.start,
    required this.end,
  });
}

class NovelSearchPage extends StatefulWidget {
  final String title;
  final List<ReaderBlock> blocks;

  const NovelSearchPage({super.key, required this.title, required this.blocks});

  @override
  State<NovelSearchPage> createState() => _NovelSearchPageState();
}

class _SearchHit {
  final int blockIndex;
  final int start;
  final int end;
  final String chapter;
  final String prefix;
  final String match;
  final String suffix;

  const _SearchHit({
    required this.blockIndex,
    required this.start,
    required this.end,
    required this.chapter,
    required this.prefix,
    required this.match,
    required this.suffix,
  });
}

class _SearchText {
  final int blockIndex;
  final bool isChapterTitle;
  final String text;

  const _SearchText({
    required this.blockIndex,
    required this.isChapterTitle,
    required this.text,
  });
}

class _SearchRequest {
  final String query;
  final List<_SearchText> blocks;

  const _SearchRequest({required this.query, required this.blocks});
}

class _SearchOutput {
  final List<_SearchHit> hits;
  final bool truncated;

  const _SearchOutput(this.hits, this.truncated);
}

const int _maxSearchHits = 200;

_SearchOutput _searchRequestSync(_SearchRequest request) {
  final query = request.query;
  final lowerQuery = query.toLowerCase();
  final hits = <_SearchHit>[];
  var chapter = '正文';
  for (final block in request.blocks) {
    if (block.isChapterTitle) {
      final title = _normalizeSearchText(block.text);
      if (title.isNotEmpty) chapter = title;
    }
    final text = block.text;
    if (text.isEmpty) continue;
    final lowerText = text.toLowerCase();
    var start = 0;
    while (start < lowerText.length) {
      final index = lowerText.indexOf(lowerQuery, start);
      if (index < 0) break;
      if (hits.length >= _maxSearchHits) {
        return _SearchOutput(hits, true);
      }
      final end = index + query.length;
      final snippetStart = math.max(0, index - 24);
      final snippetEnd = math.min(text.length, end + 36);
      final prefix =
          (snippetStart > 0 ? '…' : '') + text.substring(snippetStart, index);
      final match = text.substring(index, end);
      final suffix =
          text.substring(end, snippetEnd) +
          (snippetEnd < text.length ? '…' : '');
      hits.add(
        _SearchHit(
          blockIndex: block.blockIndex,
          start: index,
          end: end,
          chapter: chapter,
          prefix: _normalizeSearchText(prefix),
          match: _normalizeSearchText(match),
          suffix: _normalizeSearchText(suffix),
        ),
      );
      start = end;
    }
  }
  return _SearchOutput(hits, false);
}

String _normalizeSearchText(String text) {
  return text.replaceAll(RegExp(r'\s+'), ' ').trim();
}

class _NovelSearchPageState extends State<NovelSearchPage> {
  static const int _debounceMs = 200;
  static const int _isolateThreshold = 20000;

  final TextEditingController _controller = TextEditingController();
  late final List<_SearchText> _searchTexts;
  late final int _searchCharCount;
  Timer? _debounce;
  int _generation = 0;
  String _query = '';
  List<_SearchHit> _hits = const [];
  bool _truncated = false;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    final texts = <_SearchText>[];
    var count = 0;
    for (var i = 0; i < widget.blocks.length; i++) {
      final block = widget.blocks[i];
      if (block.type != ReaderBlockType.text &&
          block.type != ReaderBlockType.chapterTitle) {
        continue;
      }
      texts.add(
        _SearchText(
          blockIndex: i,
          isChapterTitle: block.type == ReaderBlockType.chapterTitle,
          text: block.text,
        ),
      );
      count += block.text.length;
    }
    _searchTexts = List.unmodifiable(texts);
    _searchCharCount = count;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _generation++;
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    final query = value.trim();
    _debounce?.cancel();
    final generation = ++_generation;
    if (query.isEmpty) {
      setState(() {
        _query = '';
        _hits = const [];
        _truncated = false;
        _searching = false;
      });
      return;
    }
    setState(() {
      _query = query;
      _hits = const [];
      _truncated = false;
      _searching = true;
    });
    _debounce = Timer(const Duration(milliseconds: _debounceMs), () {
      _runSearch(query, generation);
    });
  }

  Future<void> _runSearch(String query, int generation) async {
    final request = _SearchRequest(query: query, blocks: _searchTexts);
    final _SearchOutput output;
    if (_searchCharCount >= _isolateThreshold) {
      output = await compute(_searchRequestSync, request);
    } else {
      output = _searchRequestSync(request);
    }
    if (!mounted || generation != _generation) return;
    setState(() {
      _hits = output.hits;
      _truncated = output.truncated;
      _searching = false;
    });
  }

  void _select(_SearchHit hit) {
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(
      NovelSearchResult(
        blockIndex: hit.blockIndex,
        start: hit.start,
        end: hit.end,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    return Scaffold(
      backgroundColor: p.background,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(4, 8, 12, 8),
              decoration: BoxDecoration(
                color: p.surface,
                border: Border(bottom: BorderSide(color: p.divider)),
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: '返回',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.arrow_back_rounded, color: p.textPrimary),
                  ),
                  Expanded(
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: p.background,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.divider),
                      ),
                      child: TextField(
                        controller: _controller,
                        autofocus: true,
                        onChanged: _onQueryChanged,
                        textInputAction: TextInputAction.search,
                        style: TextStyle(fontSize: 14, color: p.textPrimary),
                        cursorColor: p.primary,
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                          ),
                          hintText: '搜索正文',
                          hintStyle: TextStyle(
                            fontSize: 14,
                            color: p.textSecondary,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 19,
                            color: p.textSecondary,
                          ),
                          prefixIconConstraints: const BoxConstraints(
                            minWidth: 38,
                            minHeight: 36,
                          ),
                          suffixIcon: _query.isEmpty
                              ? null
                              : GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    _controller.clear();
                                    _onQueryChanged('');
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 12),
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: p.textSecondary,
                                    ),
                                  ),
                                ),
                          suffixIconConstraints: const BoxConstraints(
                            minWidth: 30,
                            minHeight: 36,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: NovelFadeSwitcher(
                duration: const Duration(milliseconds: 160),
                child: KeyedSubtree(
                  key: ValueKey<String>(_bodyStateKey),
                  child: _buildBody(p),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String get _bodyStateKey {
    if (_query.isEmpty) return 'idle';
    if (_searching && _hits.isEmpty) return 'searching';
    if (_hits.isEmpty) return 'empty';
    return 'results';
  }

  Widget _buildBody(NovelPalette p) {
    if (_query.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_rounded, size: 36, color: p.textSecondary),
            const SizedBox(height: 10),
            Text(
              '输入关键词搜索正文',
              style: TextStyle(fontSize: 13, color: p.textSecondary),
            ),
          ],
        ),
      );
    }
    if (_searching && _hits.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: p.primary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '搜索中…',
              style: TextStyle(fontSize: 13, color: p.textSecondary),
            ),
          ],
        ),
      );
    }
    if (_hits.isEmpty) {
      return Center(
        child: Text(
          '未找到相关内容',
          style: TextStyle(fontSize: 13, color: p.textSecondary),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
          child: Text(
            _truncated ? '已显示前 ${_hits.length} 处结果' : '共 ${_hits.length} 处结果',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: p.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: _hits.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final hit = _hits[index];
              return Material(
                color: p.surface,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _select(hit),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.divider),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hit.chapter,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: p.primary,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text.rich(
                          TextSpan(
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.6,
                              color: p.textPrimary,
                            ),
                            children: [
                              TextSpan(text: hit.prefix),
                              TextSpan(
                                text: hit.match,
                                style: TextStyle(
                                  color: p.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              TextSpan(text: hit.suffix),
                            ],
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
