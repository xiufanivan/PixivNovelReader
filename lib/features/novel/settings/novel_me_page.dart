import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/core/widgets/user_avatar.dart';
import 'package:pixez/data/models/account.dart';
import 'package:pixez/data/models/user_preview.dart';
import 'package:pixez/data/network/api_client.dart';
import 'package:pixez/features/about/about_page.dart';
import 'package:pixez/features/user/follow_list.dart';
import 'package:pixez/features/auth/login_page.dart';
import 'package:pixez/features/novel/history/novel_history_store.dart';
import 'package:pixez/features/novel/shelf/novel_watch_list_notifier.dart';
import 'package:pixez/features/novel/settings/novel_reading_prefs_page.dart';
import 'package:pixez/features/novel/settings/novel_storage_page.dart';
import 'package:pixez/features/novel/settings/novel_network_page.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';
import 'package:pixez/features/novel/author/novel_users_page.dart';
import 'package:pixez/features/shield/shield_page.dart';
import 'package:pixez/data/stores/account_store.dart';
import 'package:pixez/data/stores/mute_store.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/core/utils/haptic_util.dart';

class NovelMePage extends ConsumerStatefulWidget {
  final VoidCallback? onOpenShelf;

  const NovelMePage({super.key, this.onOpenShelf});

  @override
  ConsumerState<NovelMePage> createState() => _NovelMePageState();
}

class _NovelMePageState extends ConsumerState<NovelMePage>
    with AutomaticKeepAliveClientMixin {
  bool _hideEmail = true;
  List<UserPreviews> _following = [];
  bool _followingHasMore = false;
  int _bookmarkCount = 0;
  bool _bookmarkHasMore = false;
  int _overviewRequestId = 0;
  String? _loadedUserId;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      _refreshOverview();
      ref.read(muteStoreProvider.notifier).init();
    });
  }

  Future<void> _refreshOverview() async {
    final requestId = ++_overviewRequestId;
    final account = ref.read(accountStoreProvider).now;
    if (account == null) {
      if (mounted) {
        setState(() {
          _following = [];
          _followingHasMore = false;
          _bookmarkCount = 0;
          _bookmarkHasMore = false;
          _loadedUserId = null;
        });
      }
      return;
    }
    final uid = int.tryParse(account.userId);
    if (uid == null) return;
    _loadedUserId = account.userId;
    ref.read(novelHistoryStoreProvider.notifier).fetch();
    ref.read(novelWatchListStoreProvider.notifier).fetch();
    try {
      final res = await apiClient.getUserFollowing(uid, 'public');
      if (!mounted || requestId != _overviewRequestId) return;
      final data = UserPreviewsResponse.fromJson(res.data);
      setState(() {
        _following = data.user_previews;
        _followingHasMore = data.next_url != null && data.next_url!.isNotEmpty;
      });
    } catch (_) {}
    try {
      final res = await apiClient.getUserBookmarkNovel(uid, 'public');
      if (!mounted || requestId != _overviewRequestId) return;
      final list = (res.data?['novels'] as List?) ?? const [];
      final next = res.data?['next_url'] as String?;
      setState(() {
        _bookmarkCount = list.length;
        _bookmarkHasMore = next != null && next.isNotEmpty;
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    ref.listen(accountStoreProvider.select((s) => s.now?.userId), (prev, next) {
      if (next != _loadedUserId) {
        _refreshOverview();
      }
    });
    final account = ref.watch(accountStoreProvider).now;
    final historyCount = ref.watch(novelHistoryStoreProvider).data.length;
    final watchCount = ref.watch(
      novelWatchListStoreProvider.select((e) => e.series.length),
    );
    final p = context.novelPalette;
    return Container(
      color: p.background,
      child: Column(
        children: [
          SafeArea(
            bottom: false,
            child: NovelPageHead(
              eyebrow: 'ACCOUNT & SETTINGS',
              title: '我的',
              trailing: NovelAvatarButton(
                account: account,
                onTap: widget.onOpenShelf,
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refreshOverview,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  if (account != null)
                    _buildAccountCard(account)
                  else
                    _buildGuestCard(),
                  if (account != null)
                    _buildStats(
                      historyCount: historyCount,
                      bookmarkText:
                          '$_bookmarkCount${_bookmarkHasMore ? '+' : ''}',
                      watchCount: watchCount,
                      followingText:
                          '${_following.length}${_followingHasMore ? '+' : ''}',
                    ),
                  if (account != null) _buildFollowingStrip(account),
                  _sectionLabel('阅读与下载'),
                  _buildSettingsGroup([
                    _settingRow(
                      icon: Icons.text_fields_rounded,
                      title: '阅读设置',
                      onTap: () => _push(const NovelReadingPrefsPage()),
                    ),
                    _settingRow(
                      icon: Icons.download_outlined,
                      warm: true,
                      title: '下载与存储',
                      onTap: () => _push(const NovelStoragePage()),
                    ),
                    _settingRow(
                      icon: Icons.lan_outlined,
                      title: '网络与连接',
                      onTap: () => _push(const NovelNetworkPage()),
                    ),
                  ]),
                  _sectionLabel('内容与隐私'),
                  _buildSettingsGroup([
                    _settingRow(
                      icon: Icons.shield_outlined,
                      title: '内容与屏蔽',
                      onTap: () => _push(ShieldPage()),
                    ),
                    _settingRow(
                      icon: Icons.info_outline_rounded,
                      title: '关于',
                      onTap: () => _push(const AboutPage()),
                    ),
                  ]),
                  if (account != null) ...[
                    const SizedBox(height: 18),
                    _buildLogoutButton(),
                  ],
                  const SizedBox(height: 18),
                  Center(
                    child: Text(
                      'Pixiv 小说工坊 · v0.3.28',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.6,
                        color: p.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountCard(AccountPersist account) {
    final p = context.novelPalette;
    final masked = account.hiddenEmail();
    return NovelFlatCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(15),
      onTap: () {
        final uid = int.tryParse(account.userId);
        if (uid != null) _push(NovelUsersPage(id: uid));
      },
      child: Row(
        children: [
          NovelAvatarButton(account: account, size: 52),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        account.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Container(
                      height: 20,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.primarySoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '已登录',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: p.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        account.mailAddress.isEmpty
                            ? account.account
                            : (_hideEmail ? masked : account.mailAddress),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                    if (account.mailAddress.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticUtil.selectionClick();
                          setState(() => _hideEmail = !_hideEmail);
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _hideEmail
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 13,
                              color: p.primary,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              _hideEmail ? '显示' : '隐藏',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: p.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, size: 20, color: p.textSecondary),
        ],
      ),
    );
  }

  Widget _buildGuestCard() {
    final p = context.novelPalette;
    return Column(
      children: [
        NovelFlatCard(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.chipBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: p.divider),
                ),
                child: Icon(
                  Icons.person_outline_rounded,
                  size: 24,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '未登录',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '登录后可收藏、追更、关注作者与发表评论',
                      style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: FilledButton.icon(
            onPressed: () => _push(LoginPage()),
            icon: const Icon(Icons.person_outline_rounded, size: 18),
            label: const Text('登录 Pixiv'),
          ),
        ),
      ],
    );
  }

  Widget _buildStats({
    required int historyCount,
    required String bookmarkText,
    required int watchCount,
    required String followingText,
  }) {
    final p = context.novelPalette;
    final items = [
      ('$historyCount', '在读'),
      (bookmarkText, '收藏'),
      ('$watchCount', '追更'),
      (followingText, '关注'),
    ];
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.divider),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: Column(
                children: [
                  Text(
                    item.$1,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.$2,
                    style: TextStyle(fontSize: 10.5, color: p.textSecondary),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFollowingStrip(AccountPersist account) {
    final p = context.novelPalette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NovelSectionHead(
          title: '我关注的作者 · ${_following.length}${_followingHasMore ? '+' : ''}',
          trailing: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              final uid = int.tryParse(account.userId);
              if (uid == null) return;
              _push(_FollowingManagePage(userId: uid));
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '管理',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.primary,
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 15, color: p.primary),
              ],
            ),
          ),
        ),
        if (_following.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20),
            alignment: Alignment.center,
            child: Text(
              '还没有关注作者，去发现页逛逛吧。',
              style: TextStyle(fontSize: 12, color: p.textSecondary),
            ),
          )
        else
          SizedBox(
            height: 132,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _following.length,
              separatorBuilder: (_, __) => const SizedBox(width: 9),
              itemBuilder: (context, index) {
                final item = _following[index];
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _push(NovelUsersPage(id: item.user.id)),
                  child: Container(
                    width: 108,
                    padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.divider),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.primarySoft,
                            shape: BoxShape.circle,
                            border: Border.all(color: p.divider),
                          ),
                          child: ClipOval(
                            child: PainterAvatar(
                              url: item.user.profileImageUrls.medium,
                              id: item.user.id,
                              size: const Size(42, 42),
                            ),
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          item.user.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.novels.isNotEmpty
                              ? '${item.novels.length} 部作品'
                              : '查看主页',
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 10,
                            color: p.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 7),
                        NovelChip(text: '已关注'),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: context.novelPalette.textSecondary,
        ),
      ),
    );
  }

  Widget _buildSettingsGroup(List<Widget> rows) {
    final p = context.novelPalette;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i != rows.length - 1)
              Divider(height: 1, thickness: 1, color: p.divider),
          ],
        ],
      ),
    );
  }

  Widget _settingRow({
    required IconData icon,
    required String title,
    String? subtitle,
    bool warm = false,
    VoidCallback? onTap,
  }) {
    final p = context.novelPalette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: warm ? p.primarySoft : p.chipBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: warm ? p.primary : p.textPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: p.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 19,
                color: p.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogoutButton() {
    final p = context.novelPalette;
    return SizedBox(
      height: 46,
      child: OutlinedButton.icon(
        onPressed: _confirmLogout,
        style: OutlinedButton.styleFrom(
          foregroundColor: p.danger,
          side: BorderSide(color: p.divider),
          backgroundColor: p.surface,
          shape: const StadiumBorder(),
        ),
        icon: const Icon(Icons.logout_rounded, size: 17),
        label: const Text(
          '退出登录',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final ok = await showNovelConfirmDialog(
      context,
      title: '退出登录？',
      confirmText: '退出',
      danger: true,
    );
    if (ok) {
      await ref.read(accountStoreProvider.notifier).deleteAll();
      if (mounted) {
        setState(() {
          _following = [];
          _bookmarkCount = 0;
          _loadedUserId = null;
        });
      }
    }
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }
}

class _FollowingManagePage extends StatelessWidget {
  final int userId;

  const _FollowingManagePage({required this.userId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('我关注的作者')),
      body: FollowList(id: userId),
    );
  }
}
