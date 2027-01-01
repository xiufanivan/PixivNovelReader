import 'package:easy_refresh/easy_refresh.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:pixez/data/models/novel_watch_list_model.dart';
import 'package:pixez/data/network/api_client.dart';
import 'package:pixez/features/novel/shelf/novel_watch_seen_store.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'novel_watch_list_notifier.freezed.dart';
part 'novel_watch_list_notifier.g.dart';

@freezed
abstract class NovelWatchListState with _$NovelWatchListState {
  const factory NovelWatchListState({
    @Default([]) List<NovelSeriesModel> series,
    NovelWatchListModel? model,
    String? errorMessage,
    @Default(false) bool isLoading,
  }) = _NovelWatchListState;
}

@riverpod
class NovelWatchListStore extends _$NovelWatchListStore {
  EasyRefreshController controller = EasyRefreshController(
    controlFinishLoad: true,
    controlFinishRefresh: true,
  );
  bool _hasLoaded = false;
  Future<void>? _activeFetch;
  Future<void>? _activeLoadMore;

  @override
  NovelWatchListState build() {
    return const NovelWatchListState();
  }

  /// 书架预取后，追更页首次挂载时复用同一次加载，避免重复请求。
  Future<void> ensureLoaded() {
    if (_hasLoaded) return Future<void>.value();
    return _activeFetch ?? fetch();
  }

  Future<void> fetch() {
    final future = _fetchInternal();
    _activeFetch = future;
    return future.whenComplete(() {
      if (identical(_activeFetch, future)) _activeFetch = null;
    });
  }

  Future<void> _fetchInternal() async {
    state = state.copyWith(isLoading: true);
    try {
      final response = await apiClient.watchListNovel();
      if (!ref.mounted) return;
      final data = NovelWatchListModel.fromJson(response.data);
      final nextUrl = data.nextUrl;
      controller.finishRefresh(IndicatorResult.success);
      if (nextUrl != null) {
        controller.resetFooter();
      }
      state = state.copyWith(
        series: data.series,
        model: data,
        isLoading: false,
      );
      _hasLoaded = true;
      try {
        await ref
            .read(novelWatchSeenStoreProvider.notifier)
            .ensureBaseline(data.series);
      } catch (_) {}
    } catch (e) {
      if (!ref.mounted) return;
      controller.finishRefresh(IndicatorResult.fail);
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
    }
  }

  // load more
  Future<void> loadMore() {
    final active = _activeLoadMore;
    if (active != null) return active;
    final future = _loadMoreInternal();
    _activeLoadMore = future;
    return future.whenComplete(() {
      if (identical(_activeLoadMore, future)) _activeLoadMore = null;
    });
  }

  Future<void> _loadMoreInternal() async {
    try {
      var nextUrl = state.model?.nextUrl;
      if (nextUrl == null) {
        controller.finishLoad(IndicatorResult.noMore);
        return;
      }
      final response = await apiClient.getNext(nextUrl);
      if (!ref.mounted) return;
      final data = NovelWatchListModel.fromJson(response.data);
      state = state.copyWith(
        model: data,
        series: [...state.series, ...data.series],
        isLoading: false,
      );
      try {
        await ref
            .read(novelWatchSeenStoreProvider.notifier)
            .ensureBaseline(data.series);
      } catch (_) {}
      nextUrl = data.nextUrl;
      controller.finishLoad(
        nextUrl != null ? IndicatorResult.success : IndicatorResult.noMore,
      );
    } catch (e) {
      if (!ref.mounted) return;
      controller.finishLoad(IndicatorResult.fail);
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
    }
  }
}
