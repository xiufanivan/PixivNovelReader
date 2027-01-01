import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pixez/data/models/novel_watch_list_model.dart';
import 'package:pixez/features/novel/shelf/novel_watch_seen_store.dart';

NovelSeriesModel makeSeries({
  required int id,
  required int latestContentId,
  required int count,
}) {
  return NovelSeriesModel(
    id: id,
    title: 'Series $id',
    url: null,
    maskText: null,
    publishedContentCount: count,
    lastPublishedContentDatetime: '',
    latestContentId: latestContentId,
    user: null,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'watch seen store baselines, reports updates and clears on seen',
    () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(novelWatchSeenStoreProvider.notifier);

      final initial = makeSeries(id: 1, latestContentId: 100, count: 10);
      await notifier.ensureBaseline([initial]);

      var state = container.read(novelWatchSeenStoreProvider);
      expect(state.loaded, isTrue);
      expect(state.hasUpdate(initial), isFalse);
      expect(state.updateCount([initial]), 0);

      final updated = makeSeries(id: 1, latestContentId: 101, count: 12);
      expect(state.hasUpdate(updated), isTrue);
      expect(state.newChapterCount(updated), 2);
      expect(state.updateCount([updated]), 1);

      await notifier.markSeenSeries(updated);
      state = container.read(novelWatchSeenStoreProvider);
      expect(state.hasUpdate(updated), isFalse);
      expect(state.newChapterCount(updated), 0);

      // 持久化后重新加载仍能识别后续更新。
      final next = ProviderContainer();
      addTearDown(next.dispose);
      await next.read(novelWatchSeenStoreProvider.notifier).init();
      final reloaded = next.read(novelWatchSeenStoreProvider);
      expect(reloaded.hasUpdate(updated), isFalse);
      final newer = makeSeries(id: 1, latestContentId: 102, count: 13);
      expect(reloaded.hasUpdate(newer), isTrue);
      expect(reloaded.newChapterCount(newer), 1);
    },
  );

  test('baseline never overwrites an existing seen record', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(novelWatchSeenStoreProvider.notifier);

    final initial = makeSeries(id: 2, latestContentId: 50, count: 5);
    await notifier.ensureBaseline([initial]);
    final updated = makeSeries(id: 2, latestContentId: 51, count: 6);
    await notifier.ensureBaseline([updated]);

    final state = container.read(novelWatchSeenStoreProvider);
    expect(state.hasUpdate(updated), isTrue);
  });
}
