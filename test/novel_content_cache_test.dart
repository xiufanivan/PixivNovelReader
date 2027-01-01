import 'package:flutter_test/flutter_test.dart';
import 'package:pixez/data/models/novel_recom_response.dart';
import 'package:pixez/data/models/novel_web_response.dart';
import 'package:pixez/features/novel/reader/image_text.dart';
import 'package:pixez/features/novel/reader/novel_content_cache.dart';

void main() {
  setUp(NovelContentCache.clear);

  NovelWebResponse response() => NovelWebResponse.fromJson({
    'id': '1',
    'title': '标题',
    'seriesId': null,
    'seriesTitle': null,
    'seriesIsWatched': null,
    'userId': '2',
    'coverUrl': '',
    'tags': <String>[],
    'caption': '',
    'cdate': '2020-01-01',
    'rating': {'like': 0, 'bookmark': 0, 'view': 0},
    'text': '正文',
    'marker': null,
    'illusts': null,
    'images': null,
    'seriesNavigation': null,
    'glossaryItems': null,
    'replaceableItemIds': null,
    'aiType': null,
    'isOriginal': true,
  });

  Novel novel(int id) => Novel.fromJson({
    'id': id,
    'title': '标题$id',
    'caption': '',
    'restrict': 0,
    'x_restrict': 0,
    'is_original': true,
    'image_urls': {'square_medium': '', 'medium': '', 'large': ''},
    'create_date': '2020-01-01T00:00:00',
    'tags': <Map<String, dynamic>>[],
    'page_count': 1,
    'text_length': 100,
    'user': {
      'id': 2,
      'name': '作者',
      'account': 'a',
      'profile_image_urls': {'medium': ''},
      'is_followed': false,
    },
    'series': {'id': null, 'title': null},
    'is_bookmarked': false,
    'total_bookmarks': 2,
    'total_view': 1,
    'visible': true,
    'total_comments': 0,
    'is_muted': false,
    'is_mypixiv_only': false,
    'is_x_restricted': false,
    'novel_ai_type': 0,
  });

  test('cache returns entry within ttl and expires after ttl', () {
    final now = DateTime(2026, 1, 1, 12);
    NovelContentCache.put(
      1,
      response: response(),
      spans: [NovelSpansData(NovelSpansType.normal, '正文')],
      novel: novel(1),
      now: now,
    );
    final hit = NovelContentCache.get(
      1,
      now: now.add(const Duration(minutes: 4, seconds: 59)),
    );
    expect(hit, isNotNull);
    expect(hit!.novel?.isBookmarked, false);
    expect(
      NovelContentCache.get(1, now: now.add(const Duration(minutes: 5, seconds: 1))),
      isNull,
    );
  });

  test('cache evicts least recently used entries beyond limit', () {
    final now = DateTime(2026, 1, 1, 12);
    for (var id = 1; id <= NovelContentCache.maxEntries; id++) {
      NovelContentCache.put(
        id,
        response: response(),
        spans: const [],
        novel: novel(id),
        now: now,
      );
      expect(NovelContentCache.get(id, now: now), isNotNull);
    }
    NovelContentCache.put(
      99,
      response: response(),
      spans: const [],
      novel: novel(99),
      now: now,
    );
    expect(NovelContentCache.get(99, now: now), isNotNull);
    expect(NovelContentCache.get(1, now: now), isNull);
  });
}
