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

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/data/models/account.dart';
import 'package:pixez/features/auth/login_page.dart';
import 'package:pixez/features/novel/bookmark/novel_bookmark_page.dart';
import 'package:pixez/features/novel/history/novel_recent_page.dart';
import 'package:pixez/features/novel/shelf/novel_new_list.dart';
import 'package:pixez/features/novel/shelf/novel_watch_list.dart';
import 'package:pixez/features/novel/shelf/novel_watch_list_notifier.dart';
import 'package:pixez/features/novel/shelf/novel_watch_seen_store.dart';
import 'package:pixez/features/novel/series/novel_series_page.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';
import 'package:pixez/features/novel/widgets/novel_lighting_store.dart';
import 'package:pixez/data/network/api_client.dart';
import 'package:pixez/data/stores/account_store.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/core/utils/haptic_util.dart';

class NovelNewPage extends ConsumerStatefulWidget {
  final VoidCallback? onOpenMe;
  final VoidCallback? onOpenDiscover;

  const NovelNewPage({Key? key, this.onOpenMe, this.onOpenDiscover})
    : super(key: key);

  @override
  _NovelNewPageState createState() => _NovelNewPageState();
}

class _NovelNewPageState extends ConsumerState<NovelNewPage>
    with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late TabController _tabController;
  Animation<double>? _tabAnimation;
  int _tabIndex = 0;
  String? _prefetchAccountId;
  final List<ProviderSubscription<NovelLightingState>> _prefetchSubs = [];

  static const _titles = ['最近', '动态', '收藏', '追更'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabAnimation = _tabController.animation;
    _tabController.addListener(_onTabChanged);
    _tabAnimation?.addListener(_onTabAnimation);
  }

  /// 首次进入书架时并行预取动态 / 收藏 / 追更，
  /// 后续切换 tab 时直接复用同一份数据，不再重新请求。
  void _syncPrefetchAccount(AccountPersist? account) {
    final uid = account?.userId;
    if (uid == _prefetchAccountId) return;
    final previous = _prefetchAccountId;
    _prefetchAccountId = uid;
    Future.microtask(() {
      if (!mounted || _prefetchAccountId != uid) return;
      for (final sub in _prefetchSubs) {
        sub.close();
      }
      _prefetchSubs.clear();
      if (previous != null) {
        NovelLightingStore.clearShelfCache();
        NovelSeriesNotifier.clearCache();
        ref.invalidate(novelWatchListStoreProvider);
      }
      if (uid == null) return;
      ref.read(novelWatchSeenStoreProvider.notifier).init();
      final followTag = 'shelf_follow_$uid';
      final bookmarkTag = 'shelf_bookmark_$uid';
      _prefetchSubs.add(
        ref.listenManual(
          novelLightingStoreProvider(followTag),
          (previous, next) {},
        ),
      );
      _prefetchSubs.add(
        ref.listenManual(
          novelLightingStoreProvider(bookmarkTag),
          (previous, next) {},
        ),
      );
      ref
          .read(novelLightingStoreProvider(followTag).notifier)
          .bind(() => apiClient.getNovelFollow('public'));
      final bookmarkId = int.tryParse(uid);
      if (bookmarkId != null) {
        ref
            .read(novelLightingStoreProvider(bookmarkTag).notifier)
            .bind(() => apiClient.getUserBookmarkNovel(bookmarkId, 'public'));
      }
      ref.read(novelWatchListStoreProvider.notifier).ensureLoaded();
    });
  }

  void _onTabChanged() {
    if (_tabController.index != _tabIndex && mounted) {
      setState(() => _tabIndex = _tabController.index);
    }
  }

  void _onTabAnimation() {
    if (!mounted || _tabController.indexIsChanging) return;
    final value = _tabAnimation?.value ?? _tabController.index.toDouble();
    final index = value.round().clamp(0, _titles.length - 1);
    if (index != _tabIndex) {
      setState(() => _tabIndex = index);
    }
  }

  @override
  void dispose() {
    for (final sub in _prefetchSubs) {
      sub.close();
    }
    _prefetchSubs.clear();
    _tabAnimation?.removeListener(_onTabAnimation);
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    HapticUtil.selectionClick();
    if (_tabIndex != index) {
      setState(() => _tabIndex = index);
    }
    _tabController.animateTo(index);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final account = ref.watch(accountStoreProvider).now;
    _syncPrefetchAccount(account);
    if (account != null) {
      // 显式依赖保证预取数据在整个书架生命周期内不会被 autoDispose 回收；
      // 只监听“是否有内容”这一位，避免列表状态变化时重建整个书架页。
      ref.watch(
        novelLightingStoreProvider('shelf_follow_${account.userId}')
            .select((s) => s.novels.isNotEmpty),
      );
      ref.watch(
        novelLightingStoreProvider('shelf_bookmark_${account.userId}')
            .select((s) => s.novels.isNotEmpty),
      );
    }
    final watchSeries = ref.watch(
      novelWatchListStoreProvider.select((e) => e.series),
    );
    final seenState = ref.watch(novelWatchSeenStoreProvider);
    final updateCount = seenState.updateCount(watchSeries);
    final p = context.novelPalette;
    return Container(
      color: p.background,
      child: Column(
        children: [
          SafeArea(
            bottom: false,
            child: NovelPageHead(
              eyebrow: 'PIXIV NOVEL WORKSHOP',
              title: '书架',
              trailing: NovelAvatarButton(
                account: account,
                onTap: widget.onOpenMe,
              ),
            ),
          ),
          NovelPillTabs(
            labels: _titles,
            selectedIndex: _tabIndex,
            badges: [0, 0, 0, updateCount],
            onChanged: _selectTab,
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                NovelRecentPage(onDiscover: widget.onOpenDiscover),
                account != null
                    ? NovelNewList(
                        key: ValueKey('shelf_follow_${account.userId}'),
                        providerTag: 'shelf_follow_${account.userId}',
                      )
                    : _buildLoginPrompt(
                        icon: Icons.rss_feed_rounded,
                        title: '登录后查看动态',
                        subtitle: '关注作者的新作会出现在这里。',
                      ),
                account != null
                    ? NovelBookmarkPage(
                        key: ValueKey('shelf_bookmark_${account.userId}'),
                        providerTag: 'shelf_bookmark_${account.userId}',
                      )
                    : _buildLoginPrompt(
                        icon: Icons.bookmark_border_rounded,
                        title: '登录后查看收藏',
                        subtitle: '收藏的小说会按公开 / 私密分组显示。',
                      ),
                account != null
                    ? NovelWatchList(
                        key: ValueKey('shelf_watch_${account.userId}'),
                      )
                    : _buildLoginPrompt(
                        icon: Icons.notifications_none_rounded,
                        title: '登录后查看追更',
                        subtitle: '追更的系列更新会在这里提醒你。',
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginPrompt({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return NovelEmptyState(
      icon: icon,
      title: title,
      subtitle: subtitle,
      actionLabel: '登录 Pixiv',
      onAction: () {
        Navigator.of(
          context,
          rootNavigator: true,
        ).push(MaterialPageRoute(builder: (_) => LoginPage()));
      },
    );
  }

  @override
  bool get wantKeepAlive => true;
}

/// 空书架时可复用的账号卡片提示。
class NovelAccountPrompt extends StatelessWidget {
  final AccountPersist? account;

  const NovelAccountPrompt({super.key, this.account});

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(p.cardRadius),
        border: Border.all(color: p.divider),
      ),
      child: Row(
        children: [
          NovelAvatarButton(account: account, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  account?.name ?? '未登录',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  account == null ? '登录后同步收藏、追更与评论' : '已登录 Pixiv',
                  style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
