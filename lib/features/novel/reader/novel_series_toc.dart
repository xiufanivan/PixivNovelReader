import 'package:pixez/data/models/novel_recom_response.dart';
import 'package:pixez/data/models/novel_series_detail.dart';
import 'package:pixez/data/network/api_client.dart';

class _SeriesTocCacheEntry {
  final List<Novel> novels;
  final DateTime savedAt;

  const _SeriesTocCacheEntry(this.novels, this.savedAt);
}

class NovelSeriesTocService {
  static const Duration _cacheTtl = Duration(minutes: 5);
  static const int _maxCacheEntries = 6;
  static final Map<int, _SeriesTocCacheEntry> _cache = {};

  static Future<List<Novel>> fetch(int seriesId) async {
    final cached = _cache[seriesId];
    if (cached != null &&
        DateTime.now().difference(cached.savedAt) <= _cacheTtl) {
      return cached.novels;
    }
    final result = <Novel>[];
    final seen = <int>{};
    var response = await apiClient.novelSeries(seriesId);
    var parsed = NovelSeriesResponse.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
    void absorb(NovelSeriesResponse data) {
      for (final n in data.novels) {
        if (seen.add(n.id)) result.add(n);
      }
    }

    absorb(parsed);
    var next = parsed.nextUrl;
    var guard = 0;
    while (next != null && next.trim().isNotEmpty && guard < 100) {
      guard++;
      response = await apiClient.getNext(next);
      parsed = NovelSeriesResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
      absorb(parsed);
      next = parsed.nextUrl;
    }
    final frozen = List<Novel>.unmodifiable(result);
    _cache.remove(seriesId);
    _cache[seriesId] = _SeriesTocCacheEntry(frozen, DateTime.now());
    while (_cache.length > _maxCacheEntries) {
      _cache.remove(_cache.keys.first);
    }
    return frozen;
  }
}
