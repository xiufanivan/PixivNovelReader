/*
 * Copyright (C) 2020. by perol_notsf, All rights reserved
 *
 * This program is free software: you can redistribute it and/or modify it under
 * the terms of the GNU General Public License as published by the Free Software
 * Foundation, either version 3 of the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful, but WITHOUT ANY
 * WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A
 * PARTICULAR PURPOSE.  See the GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License along with
 * this program. If not, see <http://www.gnu.org/licenses/>.
 *
 */

import 'package:easy_refresh/easy_refresh.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/core/widgets/refresh_header.dart';
import 'package:pixez/core/i18n.dart';
import 'package:pixez/core/types.dart';
import 'package:pixez/data/models/novel_recom_response.dart';
import 'package:pixez/features/novel/widgets/novel_bookmark_button.dart';
import 'package:pixez/features/novel/widgets/novel_lighting_store.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';
import 'package:pixez/features/novel/author/novel_users_page.dart';
import 'package:pixez/features/novel/reader/novel_viewer.dart';
import 'package:pixez/core/exts.dart';
import 'package:pixez/data/stores/mute_store.dart';
import 'package:pixez/app/theme/novel_theme.dart';

class NovelLightingList extends ConsumerStatefulWidget {
  final FutureGet futureGet;
  final EdgeInsetsGeometry padding;
  final bool showRank;
  final bool showSearch;
  final String searchHint;

  /// 固定缓存键。传入后可与外部预取共享同一份列表数据。
  final String? providerTag;

  const NovelLightingList({
    Key? key,
    required this.futureGet,
    this.padding = const EdgeInsets.fromLTRB(16, 0, 16, 24),
    this.showRank = false,
    this.showSearch = false,
    this.searchHint = '搜索',
    this.providerTag,
  }) : super(key: key);

  @override
  _NovelLightingListState createState() => _NovelLightingListState();
}

class _NovelLightingListState extends ConsumerState<NovelLightingList> {
  late EasyRefreshController _easyRefreshController;
  late final String _identityTag = '${identityHashCode(this)}';
  String get _tag => widget.providerTag ?? _identityTag;
  bool _initialLoading = true;
  int _bindGeneration = 0;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<Novel>? _cachedFiltered;
  List<Novel>? _cachedNovelsRef;
  MuteState? _cachedMuteRef;
  String _cachedQuery = '';
  bool? _cachedHasAny;
  List<Novel>? _cachedHasAnyNovelsRef;
  MuteState? _cachedHasAnyMuteRef;

  @override
  void initState() {
    _easyRefreshController = EasyRefreshController(
      controlFinishLoad: true,
      controlFinishRefresh: true,
    );
    super.initState();
    _bindSource(widget.futureGet, reuseExisting: widget.providerTag != null);
  }

  void _bindSource(FutureGet source, {bool reuseExisting = false}) {
    _initialLoading = true;
    final generation = ++_bindGeneration;
    Future.microtask(() async {
      if (!mounted) return;
      try {
        await ref
            .read(novelLightingStoreProvider(_tag).notifier)
            .bind(
              source,
              controller: _easyRefreshController,
              reuseExisting: reuseExisting,
            );
      } finally {
        if (mounted && generation == _bindGeneration) {
          setState(() => _initialLoading = false);
        }
      }
    });
  }

  @override
  void didUpdateWidget(NovelLightingList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.futureGet != widget.futureGet ||
        oldWidget.providerTag != widget.providerTag) {
      _bindSource(widget.futureGet);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _easyRefreshController.dispose();
    super.dispose();
  }

  List<Novel> _visibleNovels(NovelLightingState state, MuteState mute) {
    final q = _searchQuery.trim().toLowerCase();
    if (identical(_cachedNovelsRef, state.novels) &&
        identical(_cachedMuteRef, mute) &&
        _cachedQuery == q &&
        _cachedFiltered != null) {
      return _cachedFiltered!;
    }
    final filtered = state.novels.where((novel) {
      if (novel.hateByUser()) return false;
      if (q.isEmpty) return true;
      return novel.title.toLowerCase().contains(q) ||
          novel.user.name.toLowerCase().contains(q) ||
          novel.tags.any((tag) => tag.name.toLowerCase().contains(q));
    }).toList();
    _cachedNovelsRef = state.novels;
    _cachedMuteRef = mute;
    _cachedQuery = q;
    _cachedFiltered = filtered;
    return filtered;
  }

  bool _hasAnyNovel(NovelLightingState state, MuteState mute) {
    if (identical(_cachedHasAnyNovelsRef, state.novels) &&
        identical(_cachedHasAnyMuteRef, mute) &&
        _cachedHasAny != null) {
      return _cachedHasAny!;
    }
    final hasAny = state.novels.any((e) => !e.hateByUser());
    _cachedHasAnyNovelsRef = state.novels;
    _cachedHasAnyMuteRef = mute;
    _cachedHasAny = hasAny;
    return hasAny;
  }

  Widget _buildBody(BuildContext context, NovelLightingState state) {
    final mute = ref.watch(muteStoreProvider);
    if (_initialLoading && state.novels.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.errorMessage != null && state.novels.isEmpty) {
      return NovelFadeSwitcher(
        child: KeyedSubtree(
          key: const ValueKey<String>('error'),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_off_outlined,
                  size: 34,
                  color: context.novelPalette.textSecondary,
                ),
                const SizedBox(height: 10),
                Text(
                  '加载失败，请检查网络或登录状态',
                  style: TextStyle(
                    fontSize: 13,
                    color: context.novelPalette.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    ref.read(novelLightingStoreProvider(_tag).notifier).fetch();
                  },
                  child: Text(I18n.of(context).retry),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final visible = _visibleNovels(state, mute);
    final hasAny = _searchQuery.trim().isEmpty
        ? visible.isNotEmpty
        : _hasAnyNovel(state, mute);
    final stateKey = visible.isNotEmpty
        ? 'content'
        : (hasAny ? 'search_empty' : 'empty');
    return NovelFadeSwitcher(
      child: KeyedSubtree(
        key: ValueKey<String>(stateKey),
        child: _buildListBody(context, state, visible, hasAny),
      ),
    );
  }

  ListView _buildListBody(
    BuildContext context,
    NovelLightingState state,
    List<Novel> novels,
    bool hasAny,
  ) {
    final p = context.novelPalette;
    return ListView.builder(
      padding: widget.padding,
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: novels.length + (novels.isEmpty ? 1 : 0),
      itemBuilder: (context, index) {
        if (novels.isEmpty) {
          if (hasAny) {
            return const NovelEmptyState(
              icon: Icons.search_off_rounded,
              title: '没有找到相关小说',
              subtitle: '换个关键词试试。',
            );
          }
          return const NovelEmptyState(
            icon: Icons.auto_stories_outlined,
            title: '这里还没有内容',
            subtitle: '换个筛选条件，或稍后下拉刷新试试。',
          );
        }
        final Novel novel = novels[index];
        if (widget.showRank) {
          return _buildRankRow(context, novel, index);
        }
        return NovelBookRow(
          novel: novel,
          subtitle: '${novel.user.name} · ${novelLengthText(novel.textLength)}',
          onTap: () {
            Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute(
                builder: (BuildContext context) =>
                    NovelViewerPage(id: novel.id, novel: novel),
              ),
            );
          },
          onAuthorTap: () {
            Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute(
                builder: (_) => NovelUsersPage(id: novel.user.id),
              ),
            );
          },
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                novelCountText(novel.totalBookmarks),
                style: TextStyle(fontSize: 10.5, color: p.textSecondary),
              ),
              NovelBookmarkButton(novel: novel),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRankRow(BuildContext context, Novel novel, int index) {
    final p = context.novelPalette;
    final rank = index + 1;
    final rankColor = rank == 1
        ? const Color(0xFFE0A040)
        : rank == 2
        ? const Color(0xFF8AA4D8)
        : rank == 3
        ? const Color(0xFFC78D6A)
        : p.textSecondary;
    return RepaintBoundary(
      child: NovelFlatCard(
        onTap: () {
          Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(
              builder: (_) => NovelViewerPage(id: novel.id, novel: novel),
            ),
          );
        },
        padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 26,
              child: Text(
                '$rank',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: rankColor,
                ),
              ),
            ),
            const SizedBox(width: 6),
            NovelCover(
              url: novel.imageUrls.medium,
              width: 48,
              height: 64,
              radius: 8,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    novel.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'by ${novel.user.name} · ${novelLengthText(novel.textLength)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: p.textSecondary),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(
                        Icons.local_fire_department_outlined,
                        size: 13,
                        color: p.primary,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        novelCountText(novel.totalView),
                        style: TextStyle(
                          fontSize: 10.5,
                          color: p.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          novel.tags.take(2).map((e) => '#${e.name}').join(' '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: p.chipText,
                          ),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(novelLightingStoreProvider(_tag));
    final refresh = EasyRefresh(
      onLoad: () => ref.read(novelLightingStoreProvider(_tag).notifier).next(),
      onRefresh: () =>
          ref.read(novelLightingStoreProvider(_tag).notifier).fetch(),
      // 首次加载由 _bindSource 负责；EasyRefresh 只响应手动下拉刷新，
      // 否则挂载时会再请求一次，造成重复加载。
      refreshOnStart: false,
      controller: _easyRefreshController,
      header: PixezDefault.header(context),
      child: _buildBody(context, state),
    );
    if (!widget.showSearch) return refresh;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
          child: NovelShelfSearchField(
            controller: _searchController,
            hintText: widget.searchHint,
            onChanged: (v) => setState(() => _searchQuery = v),
          ),
        ),
        Expanded(child: refresh),
      ],
    );
  }
}
