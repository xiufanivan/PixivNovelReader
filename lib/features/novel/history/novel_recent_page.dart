import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/data/models/novel_persist.dart';
import 'package:pixez/data/models/novel_viewer_persist.dart';
import 'package:pixez/features/novel/history/novel_history_store.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';
import 'package:pixez/features/novel/reader/novel_viewer.dart';
import 'package:pixez/features/novel/reader/novel_progress_revision.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/app/route_observer.dart';
import 'package:pixez/core/utils/haptic_util.dart';

class NovelRecentPage extends ConsumerStatefulWidget {
  final VoidCallback? onDiscover;

  const NovelRecentPage({super.key, this.onDiscover});

  @override
  ConsumerState<NovelRecentPage> createState() => _NovelRecentPageState();
}

class _NovelRecentPageState extends ConsumerState<NovelRecentPage>
    with AutomaticKeepAliveClientMixin, RouteAware {
  final TextEditingController _searchController = TextEditingController();
  Map<int, double> _progressMap = {};
  String _query = '';
  List<NovelPersist>? _cachedFiltered;
  List<NovelPersist>? _cachedHistoryRef;
  String _cachedQuery = '';
  int _progressGeneration = 0;
  bool _routeSubscribed = false;
  bool _progressDirty = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeSubscribed) return;
    final route = ModalRoute.of(context);
    if (route == null) return;
    routeObserver.subscribe(this, route);
    _routeSubscribed = true;
  }

  @override
  void didPopNext() {
    if (_progressDirty) {
      _progressDirty = false;
      _loadProgress();
    }
  }

  @override
  void dispose() {
    if (_routeSubscribed) {
      routeObserver.unsubscribe(this);
    }
    novelProgressRevision.removeListener(_onProgressRevisionChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    novelProgressRevision.addListener(_onProgressRevisionChanged);
    Future.microtask(() {
      ref.read(novelHistoryStoreProvider.notifier).fetch();
      _loadProgress();
    });
  }

  void _onProgressRevisionChanged() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    final visible =
        (route?.isCurrent ?? true) && TickerMode.valuesOf(context).enabled;
    if (!visible) {
      _progressDirty = true;
      return;
    }
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final generation = ++_progressGeneration;
    final provider = NovelViewerPersistProvider();
    try {
      await provider.open();
      final list = await provider.getAll();
      if (!mounted || generation != _progressGeneration) return;
      final map = <int, double>{};
      for (final item in list) {
        map[item.novelId] = item.offset.clamp(0.0, 1.0);
      }
      setState(() => _progressMap = map);
    } catch (_) {}
  }

  Future<void> _openNovel(NovelPersist novel) async {
    HapticUtil.selectionClick();
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(builder: (_) => NovelViewerPage(id: novel.novelId)),
    );
    if (!mounted) return;
    ref.read(novelHistoryStoreProvider.notifier).fetch();
  }

  Future<void> _confirmClearAll() async {
    HapticUtil.selectionClick();
    final ok = await showNovelConfirmDialog(
      context,
      title: '清空最近阅读？',
      confirmText: '清空',
      danger: true,
    );
    if (ok) {
      await ref.read(novelHistoryStoreProvider.notifier).deleteAll();
    }
  }

  Future<void> _deleteOne(NovelPersist novel) async {
    HapticUtil.selectionClick();
    await ref.read(novelHistoryStoreProvider.notifier).delete(novel.novelId);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final state = ref.watch(novelHistoryStoreProvider);
    final p = context.novelPalette;
    if (state.data.isEmpty) {
      return NovelEmptyState(
        icon: Icons.schedule_rounded,
        title: '还没有阅读记录',
        subtitle: '打开任意一本小说，阅读进度会自动保存在这里。',
        actionLabel: widget.onDiscover == null ? null : '去发现好书',
        onAction: widget.onDiscover,
      );
    }
    final query = _query.trim().toLowerCase();
    final List<NovelPersist> filtered;
    if (identical(_cachedHistoryRef, state.data) &&
        _cachedQuery == query &&
        _cachedFiltered != null) {
      filtered = _cachedFiltered!;
    } else {
      filtered = query.isEmpty
          ? state.data
          : state.data
                .where(
                  (e) =>
                      e.title.toLowerCase().contains(query) ||
                      e.userName.toLowerCase().contains(query),
                )
                .toList();
      _cachedHistoryRef = state.data;
      _cachedQuery = query;
      _cachedFiltered = filtered;
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
          child: NovelShelfSearchField(
            controller: _searchController,
            hintText: '搜索最近阅读',
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(
          child: Stack(
            children: [
              if (filtered.isEmpty)
                const NovelEmptyState(
                  icon: Icons.search_off_rounded,
                  title: '没有找到相关记录',
                  subtitle: '换个关键词试试。',
                )
              else
                ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  itemCount: filtered.length + 2,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return NovelSectionHead(
                        title: '最近阅读',
                        trailing: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _confirmClearAll,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text(
                              '清空',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: p.danger,
                              ),
                            ),
                          ),
                        ),
                      );
                    }
                    if (index == filtered.length + 1) {
                      return NovelListEnd('共 ${filtered.length} 条阅读记录');
                    }
                    final novel = filtered[index - 1];
                    return _buildItem(context, novel);
                  },
                ),
              if (query.isEmpty)
                Positioned(
                  right: 18,
                  bottom: 18,
                  child: _ContinueReadingButton(
                    onTap: () => _openNovel(state.data.first),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildItem(BuildContext context, NovelPersist novel) {
    final p = context.novelPalette;
    final progress = _progressMap[novel.novelId];
    final percent = progress == null ? '未读' : '已读 ${(progress * 100).round()}%';
    return RepaintBoundary(
      child: NovelFlatCard(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
        onTap: () => _openNovel(novel),
        child: Row(
          children: [
            NovelCover(url: novel.pictureUrl, width: 50, height: 66, radius: 8),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    novel.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${novel.userName} · $percent',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: p.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: SizedBox(
                      height: 4,
                      width: double.infinity,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final value = (progress ?? 0).clamp(0.0, 1.0);
                          return Stack(
                            children: [
                              Positioned.fill(
                                child: ColoredBox(color: p.progressTrack),
                              ),
                              Container(
                                width: constraints.maxWidth * value,
                                height: 4,
                                color: p.primary,
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _deleteOne(novel),
              child: SizedBox(
                width: 32,
                height: 32,
                child: Icon(
                  Icons.close_rounded,
                  size: 17,
                  color: p.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContinueReadingButton extends StatelessWidget {
  final VoidCallback onTap;

  const _ContinueReadingButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    return Material(
      color: p.primary,
      borderRadius: BorderRadius.circular(999),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.play_arrow_rounded, size: 17, color: p.onAccent),
              const SizedBox(width: 5),
              Text(
                '继续阅读',
                style: TextStyle(
                  color: p.onAccent,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
