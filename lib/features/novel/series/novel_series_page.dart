import 'dart:async';

import 'package:bot_toast/bot_toast.dart';
import 'package:pixez/core/services/lprinter.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pixez/core/widgets/user_avatar.dart';
import 'package:pixez/core/widgets/refresh_header.dart';
import 'package:pixez/core/widgets/pixiv_image.dart';
import 'package:pixez/app/leader.dart';
import 'package:pixez/data/models/novel_recom_response.dart';
import 'package:pixez/data/models/novel_series_detail.dart';
import 'package:pixez/data/network/api_client.dart';
import 'package:pixez/features/novel/widgets/novel_bookmark_button.dart';
import 'package:pixez/features/novel/download/novel_download_dialog.dart';
import 'package:pixez/features/novel/download/novel_download_service.dart';
import 'package:pixez/features/novel/shelf/novel_watch_list_notifier.dart';
import 'package:pixez/features/novel/shelf/novel_watch_seen_store.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';
import 'package:pixez/features/novel/author/novel_users_page.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/features/novel/reader/novel_viewer.dart';
import 'package:share_plus/share_plus.dart';

final novelSeriesProvider = NotifierProvider.autoDispose
    .family<NovelSeriesNotifier, NovelSeriesState?, int>(
      NovelSeriesNotifier.new,
    );

class NovelSeriesState {
  final NovelSeriesDetail novelSeriesDetail;
  final List<Novel> novels;
  final String? nextUrl;

  NovelSeriesState(this.novelSeriesDetail, this.novels, this.nextUrl);
}

class _CachedSeriesEntry {
  final NovelSeriesState state;
  final DateTime savedAt;

  const _CachedSeriesEntry(this.state, this.savedAt);
}

class NovelSeriesNotifier extends Notifier<NovelSeriesState?> {
  NovelSeriesNotifier(this.id);

  final int id;

  static const Duration _cacheTtl = Duration(minutes: 5);
  static const int _maxCacheEntries = 8;
  static final Map<int, _CachedSeriesEntry> _cache = {};

  final EasyRefreshController refreshController = EasyRefreshController(
    controlFinishLoad: true,
    controlFinishRefresh: true,
  );
  final ValueNotifier<String?> errorNotifier = ValueNotifier<String?>(null);
  Future<void>? _activeFetch;
  Future<void>? _activeNext;

  static void clearCache() {
    _cache.clear();
  }

  void _remember(int seriesId, NovelSeriesState value) {
    _cache.remove(seriesId);
    _cache[seriesId] = _CachedSeriesEntry(value, DateTime.now());
    while (_cache.length > _maxCacheEntries) {
      _cache.remove(_cache.keys.first);
    }
  }

  Future<void> fetch() {
    final active = _activeFetch;
    if (active != null) return active;
    final future = _fetchInternal();
    _activeFetch = future;
    return future.whenComplete(() {
      if (identical(_activeFetch, future)) _activeFetch = null;
    });
  }

  Future<void> _fetchInternal() async {
    errorNotifier.value = null;
    try {
      final response = await apiClient.novelSeries(id);
      if (!ref.mounted) return;
      final detail = NovelSeriesResponse.fromJson(response.data);
      final result = NovelSeriesState(
        detail.novelSeriesDetail,
        detail.novels,
        detail.nextUrl,
      );
      _remember(id, result);
      errorNotifier.value = null;
      state = result;
      refreshController.finishRefresh();
    } catch (e) {
      LPrinter.d(e);
      if (!ref.mounted) return;
      if (state == null) {
        errorNotifier.value = '系列内容加载失败，请检查网络后重试';
      }
      refreshController.finishRefresh(IndicatorResult.fail);
    }
  }

  Future<void> onLoadNext() {
    final active = _activeNext;
    if (active != null) return active;
    final future = _onLoadNextInternal();
    _activeNext = future;
    return future.whenComplete(() {
      if (identical(_activeNext, future)) _activeNext = null;
    });
  }

  Future<void> _onLoadNextInternal() async {
    final nextUrl = state?.nextUrl;
    if (nextUrl != null && nextUrl.isNotEmpty) {
      try {
        final response = await apiClient.getNext(nextUrl);
        if (!ref.mounted) return;
        final current = state;
        if (current == null) return;
        final detail = NovelSeriesResponse.fromJson(response.data);
        final result = NovelSeriesState(
          detail.novelSeriesDetail,
          current.novels + detail.novels,
          detail.nextUrl,
        );
        state = result;
        _remember(id, result);
        refreshController.finishLoad(
          IndicatorResult.success,
          detail.nextUrl == null || detail.nextUrl!.isEmpty,
        );
      } catch (e) {
        LPrinter.d(e);
        if (!ref.mounted) return;
        refreshController.finishLoad(IndicatorResult.fail);
      }
    } else {
      refreshController.finishLoad(IndicatorResult.success, true);
    }
  }

  Future<bool> addWatchlist() async {
    final current = state;
    if (current == null) return false;
    try {
      await apiClient.watchListNovelAdd(id.toString());
      if (!ref.mounted) return true;
      final latest = state ?? current;
      final updatedDetail = latest.novelSeriesDetail;
      updatedDetail.watchlistAdded = true;
      final result = NovelSeriesState(
        updatedDetail,
        latest.novels,
        latest.nextUrl,
      );
      state = result;
      _remember(id, result);
      return true;
    } catch (e) {
      LPrinter.d(e);
      return false;
    }
  }

  Future<bool> removeWatchlist() async {
    final current = state;
    if (current == null) return false;
    try {
      await apiClient.watchListNovelDelete(id.toString());
      if (!ref.mounted) return true;
      final latest = state ?? current;
      final updatedDetail = latest.novelSeriesDetail;
      updatedDetail.watchlistAdded = false;
      final result = NovelSeriesState(
        updatedDetail,
        latest.novels,
        latest.nextUrl,
      );
      state = result;
      _remember(id, result);
      return true;
    } catch (e) {
      LPrinter.d(e);
      return false;
    }
  }

  @override
  NovelSeriesState? build() {
    ref.onDispose(() {
      refreshController.dispose();
      errorNotifier.dispose();
    });
    final cached = _cache[id];
    if (cached != null &&
        DateTime.now().difference(cached.savedAt) <= _cacheTtl) {
      return cached.state;
    }
    return null;
  }
}

class NovelSeriesPage extends HookConsumerWidget {
  final int id;
  const NovelSeriesPage(this.id, {Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = novelSeriesProvider(id);
    final data = ref.watch(provider);
    final watchBusy = useState(false);
    final refreshState = useState(0);
    final p = context.novelPalette;
    useEffect(() {
      Future.microtask(() => ref.read(provider.notifier).fetch());
      return null;
    }, [id]);
    useEffect(() {
      final current = data;
      if (current == null) return null;
      final detail = current.novelSeriesDetail;
      if (detail.watchlistAdded != true) return null;
      final cached = ref.read(novelWatchListStoreProvider).series;
      for (final item in cached) {
        if (item.id != detail.id) continue;
        Future.microtask(() {
          ref.read(novelWatchSeenStoreProvider.notifier).markSeenSeries(item);
        });
        break;
      }
      return null;
    }, [data]);
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: p.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          '系列详情',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: p.textPrimary,
          ),
        ),
        actions: [
          IconButton(
            tooltip: '下载整个合集',
            onPressed: data == null
                ? null
                : () {
                    final detail = data.novelSeriesDetail;
                    showNovelDownloadDialog(
                      context,
                      heading: '下载整个合集',
                      subtitle: '${detail.contentCount} 篇 · ${detail.title}',
                      defaultBaseName: detail.title,
                      loadBook: (report, cancelToken) =>
                          NovelDownloadService().fetchSeriesBook(
                            id,
                            onProgress: report,
                            cancelToken: cancelToken,
                          ),
                    );
                  },
            icon: Icon(
              Icons.download_rounded,
              color: data == null ? p.textSecondary : p.textPrimary,
            ),
          ),
          Builder(
            builder: (context) {
              return IconButton(
                tooltip: '分享',
                onPressed: () {
                  final box = context.findRenderObject() as RenderBox?;
                  final pos = box != null
                      ? box.localToGlobal(Offset.zero) & box.size
                      : null;
                  final link = "https://www.pixiv.net/novel/series/$id";
                  SharePlus.instance.share(
                    ShareParams(text: link, sharePositionOrigin: pos),
                  );
                },
                icon: Icon(Icons.ios_share_rounded, color: p.textPrimary),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: EasyRefresh(
        refreshOnStart: false,
        controller: ref.read(provider.notifier).refreshController,
        header: PixezDefault.header(context),
        onLoad: () async {
          await ref.read(provider.notifier).onLoadNext();
        },
        onRefresh: () async {
          await ref.read(provider.notifier).fetch();
        },
        child: Builder(
          builder: (context) {
            final errorListenable = ref.read(provider.notifier).errorNotifier;
            return ValueListenableBuilder<String?>(
              valueListenable: errorListenable,
              builder: (context, error, _) {
                Widget content;
                if (data == null) {
                  if (error != null) {
                    content = KeyedSubtree(
                      key: const ValueKey<String>('series-error'),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          const SizedBox(height: 170),
                          Icon(
                            Icons.cloud_off_rounded,
                            size: 42,
                            color: p.textSecondary,
                          ),
                          const SizedBox(height: 14),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              error,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.5,
                                color: p.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Center(
                            child: FilledButton.icon(
                              onPressed: () =>
                                  ref.read(provider.notifier).fetch(),
                              icon: const Icon(Icons.refresh_rounded, size: 17),
                              label: const Text('重新加载'),
                            ),
                          ),
                        ],
                      ),
                    );
                  } else {
                    content = KeyedSubtree(
                      key: const ValueKey<String>('series-loading'),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          const SizedBox(height: 220),
                          Center(
                            child: CircularProgressIndicator(color: p.primary),
                          ),
                        ],
                      ),
                    );
                  }
                } else {
                  final detail = data.novelSeriesDetail;
                  final caption = (detail.caption ?? '').trim();
                  final isWatched = detail.watchlistAdded == true;
                  content = KeyedSubtree(
                    key: const ValueKey<String>('series-content'),
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  detail.title,
                                  style: TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800,
                                    height: 1.3,
                                    color: p.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    Leader.push(
                                      context,
                                      NovelUsersPage(id: detail.user.id),
                                    );
                                  },
                                  child: Row(
                                    children: [
                                      PainterAvatar(
                                        url:
                                            detail.user.profileImageUrls.medium,
                                        id: detail.user.id,
                                        size: const Size(26, 26),
                                      ),
                                      const SizedBox(width: 7),
                                      Expanded(
                                        child: Text(
                                          detail.user.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: p.textSecondary,
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        size: 18,
                                        color: p.textSecondary,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    _pillStat(
                                      p,
                                      Icons.menu_book_outlined,
                                      '${detail.contentCount} 篇',
                                    ),
                                    _pillStat(
                                      p,
                                      Icons.notes_rounded,
                                      novelLengthText(
                                        detail.totalCharacterCount,
                                      ),
                                    ),
                                    if (detail.isConcluded)
                                      _pillStat(
                                        p,
                                        Icons.check_circle_outline_rounded,
                                        '已完结',
                                      ),
                                  ],
                                ),
                                if (caption.isNotEmpty) ...[
                                  const SizedBox(height: 14),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.fromLTRB(
                                      15,
                                      13,
                                      15,
                                      14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.surface,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: p.divider),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '简介',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: p.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          caption,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            height: 1.6,
                                            color: p.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: watchBusy.value
                                            ? null
                                            : () async {
                                                watchBusy.value = true;
                                                try {
                                                  final notifier = ref.read(
                                                    provider.notifier,
                                                  );
                                                  final ok = isWatched
                                                      ? await notifier
                                                            .removeWatchlist()
                                                      : await notifier
                                                            .addWatchlist();
                                                  if (!context.mounted) return;
                                                  if (!ok) {
                                                    BotToast.showText(
                                                      text: '操作失败，请稍后重试',
                                                    );
                                                    return;
                                                  }
                                                  await ref
                                                      .read(
                                                        novelWatchListStoreProvider
                                                            .notifier,
                                                      )
                                                      .fetch();
                                                } finally {
                                                  if (context.mounted) {
                                                    watchBusy.value = false;
                                                  }
                                                }
                                              },
                                        child: Opacity(
                                          opacity: watchBusy.value ? 0.55 : 1,
                                          child: Container(
                                            height: 42,
                                            decoration: BoxDecoration(
                                              color: isWatched
                                                  ? p.primarySoft
                                                  : p.surface,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: isWatched
                                                    ? p.primary
                                                    : p.divider,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                NovelBookmarkIcon(
                                                  active: isWatched,
                                                  size: 17,
                                                  activeColor: p.primary,
                                                  inactiveColor: p.textPrimary,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  isWatched ? '已追更' : '追更系列',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                    color: isWatched
                                                        ? p.primary
                                                        : p.textPrimary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (data.novels.isNotEmpty) ...[
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: FilledButton.icon(
                                          style: FilledButton.styleFrom(
                                            minimumSize: const Size(0, 42),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                            ),
                                            shape: const StadiumBorder(),
                                            backgroundColor: p.primary,
                                            foregroundColor: p.onAccent,
                                          ),
                                          onPressed: () {
                                            Leader.push(
                                              context,
                                              NovelViewerPage(
                                                id: data.novels.last.id,
                                              ),
                                            );
                                          },
                                          icon: const Icon(
                                            Icons.play_arrow_rounded,
                                            size: 18,
                                          ),
                                          label: const Text(
                                            '阅读最新',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(18, 14, 18, 2),
                            child: Row(
                              children: [
                                Text(
                                  '全部内容',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: p.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '共 ${detail.contentCount} 篇',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final novel = data.novels[index];
                            return _buildItem(
                              context,
                              novel,
                              index,
                              refreshState,
                            );
                          }, childCount: data.novels.length),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 24)),
                      ],
                    ),
                  );
                }
                return NovelFadeSwitcher(child: content);
              },
            );
          },
        ),
      ),
    );
  }

  Widget _pillStat(NovelPalette p, IconData icon, String text) {
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: p.textSecondary),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItem(
    BuildContext context,
    Novel novel,
    int index,
    ValueNotifier<int> refreshState,
  ) {
    final p = context.novelPalette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () async {
          await Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(
              builder: (BuildContext context) =>
                  NovelViewerPage(id: novel.id, novel: novel),
            ),
          );
          refreshState.value = refreshState.value + 1;
        },
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.divider),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: PixivImage(
                  novel.imageUrls.medium,
                  width: 48,
                  height: 64,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${index + 1}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: p.primary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            novel.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              height: 1.35,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      novel.user.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, color: p.textSecondary),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        Icon(
                          Icons.bookmark_border_rounded,
                          size: 12,
                          color: p.textSecondary,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          novelCountText(novel.totalBookmarks),
                          style: TextStyle(
                            fontSize: 10.5,
                            color: p.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.visibility_outlined,
                          size: 12,
                          color: p.textSecondary,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          novelCountText(novel.totalView),
                          style: TextStyle(
                            fontSize: 10.5,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              NovelBookmarkButton(novel: novel),
            ],
          ),
        ),
      ),
    );
  }
}
