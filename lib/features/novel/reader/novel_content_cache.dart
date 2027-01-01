import 'dart:collection';

import 'package:pixez/data/models/novel_recom_response.dart';
import 'package:pixez/data/models/novel_web_response.dart';
import 'package:pixez/features/novel/reader/image_text.dart';

class CachedNovelContent {
  final NovelWebResponse response;
  final List<NovelSpansData> spans;
  final Novel? novel;
  final DateTime cachedAt;

  const CachedNovelContent({
    required this.response,
    required this.spans,
    required this.novel,
    required this.cachedAt,
  });
}

/// 最近阅读正文的短时内存缓存：退出后重新进入可在几毫秒内恢复正文，
/// 无需重新请求网页、解析 HTML 和构建 spans。
class NovelContentCache {
  static const Duration ttl = Duration(minutes: 5);
  static const int maxEntries = 3;
  static final LinkedHashMap<int, CachedNovelContent> _entries =
      LinkedHashMap<int, CachedNovelContent>();

  static CachedNovelContent? get(int novelId, {DateTime? now}) {
    final entry = _entries.remove(novelId);
    if (entry == null) return null;
    final current = now ?? DateTime.now();
    if (current.difference(entry.cachedAt) > ttl) {
      return null;
    }
    // 重新插入到末尾，维持 LRU 顺序。
    _entries[novelId] = entry;
    return entry;
  }

  static void put(
    int novelId, {
    required NovelWebResponse response,
    required List<NovelSpansData> spans,
    required Novel? novel,
    DateTime? now,
  }) {
    _entries.remove(novelId);
    while (_entries.length >= maxEntries) {
      _entries.remove(_entries.keys.first);
    }
    _entries[novelId] = CachedNovelContent(
      response: response,
      spans: spans,
      novel: novel,
      cachedAt: now ?? DateTime.now(),
    );
  }

  static void clear() {
    _entries.clear();
  }
}
