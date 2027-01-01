import 'package:easy_refresh/easy_refresh.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pixez/core/widgets/refresh_header.dart';
import 'package:pixez/app/leader.dart';
import 'package:pixez/core/exts.dart';
import 'package:pixez/core/i18n.dart';
import 'package:pixez/data/models/novel_watch_list_model.dart';
import 'package:pixez/features/novel/shelf/novel_watch_list_notifier.dart';
import 'package:pixez/features/novel/shelf/novel_watch_seen_store.dart';
import 'package:pixez/features/novel/series/novel_series_page.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';
import 'package:pixez/features/novel/reader/novel_viewer.dart';
import 'package:pixez/app/theme/novel_theme.dart';

class NovelWatchList extends StatefulHookConsumerWidget {
  const NovelWatchList({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _State();
}

class _State extends ConsumerState<NovelWatchList>
    with AutomaticKeepAliveClientMixin<NovelWatchList> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final controller = ref
        .watch(novelWatchListStoreProvider.notifier)
        .controller;
    final series = ref.watch(
      novelWatchListStoreProvider.select((e) => e.series),
    );
    final isLoading = ref.watch(
      novelWatchListStoreProvider.select((e) => e.isLoading),
    );
    final seenState = ref.watch(novelWatchSeenStoreProvider);
    final initialized = useState<bool>(false);
    final searchController = useTextEditingController();
    final query = useState<String>('');
    useEffect(() {
      Future.delayed(Duration.zero, () async {
        try {
          await ref.read(novelWatchListStoreProvider.notifier).ensureLoaded();
        } finally {
          if (mounted) initialized.value = true;
        }
      });
      return null;
    }, []);
    final q = query.value.trim().toLowerCase();
    final visible = useMemoized<List<NovelSeriesModel>>(() {
      if (q.isEmpty) return series;
      return series
          .where(
            (item) =>
                item.title.toLowerCase().contains(q) ||
                (item.user?.name ?? '').toLowerCase().contains(q),
          )
          .toList();
    }, [series, q]);
    final refresh = EasyRefresh.builder(
      controller: controller,
      header: PixezDefault.header(context),
      footer: PixezDefault.footer(context),
      onRefresh: () async {
        ref.read(novelWatchListStoreProvider.notifier).fetch();
      },
      onLoad: () async {
        ref.read(novelWatchListStoreProvider.notifier).loadMore();
      },
      childBuilder: (context, physics) {
        if (series.isEmpty && (isLoading || !initialized.value)) {
          return const Center(child: CircularProgressIndicator());
        }
        final searchEmpty = visible.isEmpty && series.isNotEmpty;
        final stateKey = visible.isNotEmpty
            ? 'content'
            : (searchEmpty ? 'search_empty' : 'empty');
        return NovelFadeSwitcher(
          child: KeyedSubtree(
            key: ValueKey<String>(stateKey),
            child: CustomScrollView(
              physics: physics,
              slivers: [
                if (visible.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: NovelEmptyState(
                      icon: searchEmpty
                          ? Icons.search_off_rounded
                          : Icons.notifications_none_rounded,
                      title: searchEmpty ? '没有找到相关追更' : '还没有追更的系列',
                      subtitle: searchEmpty
                          ? '换个关键词试试。'
                          : '在系列页面追更后，这里会显示最新更新。',
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: NovelSeriesItem(
                            data: visible[index],
                            hasUpdate: seenState.hasUpdate(visible[index]),
                            newChapters: seenState.newChapterCount(
                              visible[index],
                            ),
                          ),
                        );
                      }, childCount: visible.length),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (series.isEmpty) return refresh;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
          child: NovelShelfSearchField(
            controller: searchController,
            hintText: '搜索追更系列',
            onChanged: (v) => query.value = v,
          ),
        ),
        Expanded(child: refresh),
      ],
    );
  }
}

class NovelSeriesItem extends ConsumerWidget {
  final NovelSeriesModel data;
  final bool hasUpdate;
  final int newChapters;

  const NovelSeriesItem({
    super.key,
    required this.data,
    this.hasUpdate = false,
    this.newChapters = 0,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.novelPalette;
    final updateLabel = newChapters > 0 ? '更新 +$newChapters' : '有更新';
    return RepaintBoundary(
      child: NovelFlatCard(
        margin: const EdgeInsets.only(top: 0),
        padding: const EdgeInsets.all(10),
        onTap: () {
          ref.read(novelWatchSeenStoreProvider.notifier).markSeenSeries(data);
          Leader.push(context, NovelSeriesPage(data.id));
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NovelCover(url: data.url ?? '', width: 58, height: 80),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${data.user?.name ?? ''} · 共 ${data.publishedContentCount} 篇',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: p.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '更新于 ${data.lastPublishedContentDatetime.toShortTime()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: p.textSecondary,
                          ),
                        ),
                      ),
                      if (hasUpdate) ...[
                        const SizedBox(width: 6),
                        Container(
                          height: 20,
                          padding: const EdgeInsets.symmetric(horizontal: 7),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.primarySoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            updateLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: p.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Leader.push(
                        context,
                        NovelViewerPage(id: data.latestContentId),
                      );
                    },
                    child: Container(
                      height: 30,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: p.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            I18n.of(context).view_latest,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: p.onAccent,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 15,
                            color: p.onAccent,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
