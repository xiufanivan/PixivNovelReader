import 'dart:convert';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pixez/data/models/novel_watch_list_model.dart';

/// 某个系列上次被查看时的更新标记。
class NovelWatchSeenRecord {
  final int contentId;
  final int count;
  final int seenAt;

  const NovelWatchSeenRecord({
    required this.contentId,
    required this.count,
    required this.seenAt,
  });

  factory NovelWatchSeenRecord.fromJson(Map<String, dynamic> json) {
    return NovelWatchSeenRecord(
      contentId: (json['content_id'] as num?)?.toInt() ?? 0,
      count: (json['count'] as num?)?.toInt() ?? 0,
      seenAt: (json['seen_at'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'content_id': contentId,
    'count': count,
    'seen_at': seenAt,
  };
}

class NovelWatchSeenState {
  final Map<int, NovelWatchSeenRecord> records;
  final bool loaded;

  const NovelWatchSeenState({this.records = const {}, this.loaded = false});

  bool hasUpdate(NovelSeriesModel series) {
    if (series.latestContentId <= 0) return false;
    final record = records[series.id];
    if (record == null) return false;
    return record.contentId != series.latestContentId;
  }

  int newChapterCount(NovelSeriesModel series) {
    if (!hasUpdate(series)) return 0;
    final record = records[series.id];
    if (record == null) return 0;
    final delta = series.publishedContentCount - record.count;
    return delta > 0 ? delta : 0;
  }

  int updateCount(Iterable<NovelSeriesModel> series) {
    var total = 0;
    for (final item in series) {
      if (hasUpdate(item)) total++;
    }
    return total;
  }
}

final novelWatchSeenStoreProvider =
    NotifierProvider<NovelWatchSeenStore, NovelWatchSeenState>(
      NovelWatchSeenStore.new,
    );

class NovelWatchSeenStore extends Notifier<NovelWatchSeenState> {
  static const _prefsKey = 'novel_watch_seen_v1';
  SharedPreferences? _prefs;
  Future<void>? _loading;

  @override
  NovelWatchSeenState build() => const NovelWatchSeenState();

  Future<void> init({bool force = false}) async {
    if (force) {
      _loading = _load();
      await _loading;
      return;
    }
    await _ensureLoaded();
  }

  Future<void> _ensureLoaded() async {
    if (state.loaded) return;
    _loading ??= _load();
    await _loading;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    final records = <int, NovelWatchSeenRecord>{};
    final raw = prefs.getString(_prefsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          for (final entry in decoded.entries) {
            final id = int.tryParse(entry.key.toString());
            if (id == null || entry.value is! Map) continue;
            records[id] = NovelWatchSeenRecord.fromJson(
              Map<String, dynamic>.from(entry.value as Map),
            );
          }
        }
      } catch (_) {
        // 本地记录损坏时按空记录处理，等待下一次基线重建。
      }
    }
    state = NovelWatchSeenState(
      records: Map.unmodifiable(records),
      loaded: true,
    );
  }

  Future<void> _persist() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    final encoded = <String, dynamic>{
      for (final entry in state.records.entries)
        entry.key.toString(): entry.value.toJson(),
    };
    await prefs.setString(_prefsKey, jsonEncode(encoded));
  }

  /// 首次见到的系列只建立基线，不标成更新。
  Future<void> ensureBaseline(Iterable<NovelSeriesModel> series) async {
    await _ensureLoaded();
    final next = Map<int, NovelWatchSeenRecord>.from(state.records);
    var changed = false;
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final item in series) {
      if (item.latestContentId <= 0) continue;
      if (next.containsKey(item.id)) continue;
      next[item.id] = NovelWatchSeenRecord(
        contentId: item.latestContentId,
        count: item.publishedContentCount,
        seenAt: now,
      );
      changed = true;
    }
    if (!changed) return;
    state = NovelWatchSeenState(records: Map.unmodifiable(next), loaded: true);
    await _persist();
  }

  Future<void> markSeenSeries(NovelSeriesModel series) {
    return markSeen(
      seriesId: series.id,
      latestContentId: series.latestContentId,
      count: series.publishedContentCount,
    );
  }

  Future<void> markSeen({
    required int seriesId,
    required int latestContentId,
    required int count,
  }) async {
    if (latestContentId <= 0) return;
    await _ensureLoaded();
    final previous = state.records[seriesId];
    if (previous != null &&
        previous.contentId == latestContentId &&
        previous.count == count) {
      return;
    }
    final next = Map<int, NovelWatchSeenRecord>.from(state.records);
    next[seriesId] = NovelWatchSeenRecord(
      contentId: latestContentId,
      count: count,
      seenAt: DateTime.now().millisecondsSinceEpoch,
    );
    state = NovelWatchSeenState(records: Map.unmodifiable(next), loaded: true);
    await _persist();
  }
}
