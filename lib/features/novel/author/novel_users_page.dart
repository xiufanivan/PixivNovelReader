import 'dart:io';

import 'package:bot_toast/bot_toast.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pixez/core/widgets/user_avatar.dart';
import 'package:pixez/core/widgets/pixiv_image.dart';
import 'package:pixez/core/plugins/document_plugin.dart';
import 'package:pixez/core/services/hoster.dart';
import 'package:pixez/core/services/pixiv_image_source.dart';
import 'package:pixez/core/i18n.dart';
import 'package:pixez/data/models/pixiv_models.dart';
import 'package:pixez/data/network/api_client.dart';
import 'package:pixez/features/user/follow_list.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';
import 'package:pixez/features/novel/author/novel_user_bookmark_page.dart';
import 'package:pixez/features/novel/author/novel_user_work_page.dart';
import 'package:pixez/features/report/report_items_page.dart';
import 'package:pixez/features/user/detail/user_detail.dart';
import 'package:pixez/features/user/user_store.dart';
import 'package:pixez/data/stores/account_store.dart';
import 'package:pixez/data/stores/mute_store.dart';
import 'package:pixez/data/stores/save_store.dart';
import 'package:pixez/data/stores/user_setting.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/core/utils/haptic_util.dart';
import 'package:share_plus/share_plus.dart';

class NovelUsersPage extends ConsumerStatefulWidget {
  final int id;
  final String? heroTag;

  const NovelUsersPage({Key? key, required this.id, this.heroTag})
    : super(key: key);

  @override
  ConsumerState<NovelUsersPage> createState() => _NovelUsersPageState();
}

class _NovelUsersPageState extends ConsumerState<NovelUsersPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late final String _workTag = '${identityHashCode(this)}work';
  late final String _bookMarkTag = '${identityHashCode(this)}bookmark';
  UserState _userState = const UserState();

  @override
  void initState() {
    _tabController = TabController(length: 3, vsync: this);
    super.initState();
    Future.microtask(() {
      ref.read(userStoreProvider(widget.id, null).notifier).firstFetch();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _userState = ref.watch(userStoreProvider(widget.id, null));
    final p = context.novelPalette;
    return Scaffold(
      appBar: AppBar(
        title: const Text('作者主页'),
        actions: [
          Builder(
            builder: (context) {
              return IconButton(
                icon: Icon(Icons.ios_share_rounded, color: p.textPrimary),
                onPressed: () {
                  final box = context.findRenderObject() as RenderBox?;
                  final pos = box != null
                      ? box.localToGlobal(Offset.zero) & box.size
                      : null;
                  final link = "https://www.pixiv.net/users/${widget.id}";
                  SharePlus.instance.share(
                    ShareParams(text: link, sharePositionOrigin: pos),
                  );
                },
              );
            },
          ),
          _buildPopMenu(context),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: _buildHeaderCard(context),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: _buildTabBar(context),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                NovelUserWorkPage(id: widget.id, tag: _workTag),
                NovelUserBookmarkPage(id: widget.id, tag: _bookMarkTag),
                UserDetailPage(
                  key: const PageStorageKey('NovelTab2'),
                  userDetail: _userState.userDetail,
                  isNewNested: false,
                  isNovel: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderCard(BuildContext context) {
    final p = context.novelPalette;
    final user = _userState.user;
    final detail = _userState.userDetail;
    final bgUrl = detail?.profile.background_image_url;
    final comment = detail?.user.comment ?? '';
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (bgUrl != null && bgUrl.isNotEmpty)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onLongPress: () => _showSaveBgDialog(context, bgUrl),
              child: SizedBox(
                height: 88,
                child: CachedNetworkImage(
                  imageUrl: bgUrl,
                  fit: BoxFit.cover,
                  cacheManager: pixivCacheManager,
                  httpHeaders: Hoster.header(url: bgUrl),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PainterAvatar(
                      url: user?.profileImageUrls.medium ?? '',
                      id: user?.id ?? widget.id,
                      size: const Size(52, 52),
                      onTap: () => _showSaveAvatarDialog(),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.name ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (BuildContext context) {
                                    return Scaffold(
                                      appBar: AppBar(
                                        title: Text(I18n.of(context).followed),
                                      ),
                                      body: FollowList(
                                        id: widget.id,
                                        isNovel: true,
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                            child: Text(
                              detail == null
                                  ? ''
                                  : '${detail.profile.total_follow_users} ${I18n.of(context).follow}',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: p.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildFollowButton(context),
                  ],
                ),
                if (comment.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    comment,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFollowButton(BuildContext context) {
    final p = context.novelPalette;
    if (_userState.userDetail == null) {
      return const SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    final followed = _userState.isFollow;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggleFollow,
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: followed ? p.primarySoft : p.primary,
          borderRadius: BorderRadius.circular(999),
          border: followed ? Border.all(color: p.divider) : null,
        ),
        child: Text(
          followed ? I18n.of(context).followed : I18n.of(context).follow,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: followed ? p.primary : p.onAccent,
          ),
        ),
      ),
    );
  }

  void _toggleFollow() {
    final account = ref.read(accountStoreProvider).now;
    if (account == null) {
      BotToast.showText(text: '请先登录');
      return;
    }
    if (int.parse(account.userId) == widget.id) return;
    HapticUtil.selectionClick();
    ref
        .read(userStoreProvider(widget.id, null).notifier)
        .follow(needPrivate: false);
  }

  Widget _buildTabBar(BuildContext context) {
    final p = context.novelPalette;
    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.divider),
      ),
      child: TabBar(
        controller: _tabController,
        onTap: (_) => HapticUtil.selectionClick(),
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: p.primarySoft,
          borderRadius: BorderRadius.circular(999),
        ),
        labelColor: p.primary,
        unselectedLabelColor: p.textSecondary,
        labelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        splashFactory: NoSplash.splashFactory,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        physics: const NeverScrollableScrollPhysics(),
        tabs: [
          Tab(text: I18n.of(context).works),
          Tab(text: I18n.of(context).bookmark),
          Tab(text: I18n.of(context).user_page_info_title),
        ],
      ),
    );
  }

  Future<void> _showSaveBgDialog(BuildContext context, String url) async {
    final ok = await showNovelConfirmDialog(
      context,
      title: I18n.of(context).save,
      confirmText: I18n.of(context).ok,
    );
    if (ok) await _saveUserBg(url);
  }

  Future<void> _saveUserBg(String url) async {
    try {
      final userSetting = ref.read(userSettingProvider);
      final sourceUrl = PixivImageSource.resolve(
        url,
        networkMode: userSetting.networkMode,
        pictureSource: userSetting.pictureSource,
      );
      final result = await pixivCacheManager!.downloadFile(
        sourceUrl,
        authHeaders: {'referer': 'https://app-api.pixiv.net/'},
      );
      final bytes = await result.file.readAsBytes();
      await DocumentPlugin.save(bytes, "${widget.id}_bg.jpg");
      BotToast.showText(text: I18n.of(context).saved);
    } catch (e) {
      BotToast.showText(text: I18n.of(context).failed);
    }
  }

  Future<void> _saveUserC() async {
    final detail = _userState.userDetail;
    if (detail == null) return;
    var url = detail.user.profileImageUrls.medium;
    String meme = url.split(".").last;
    if (meme.isEmpty) meme = "jpg";
    var replaceAll = detail.user.name
        .replaceAll("/", "")
        .replaceAll("\\", "")
        .replaceAll(":", "")
        .replaceAll("*", "")
        .replaceAll("?", "")
        .replaceAll(">", "")
        .replaceAll("|", "")
        .replaceAll("<", "");
    String fileName = "${replaceAll}_${detail.user.id}.${meme}";
    try {
      String tempFile = (await getTemporaryDirectory()).path + "/$fileName";
      final dio = Dio(BaseOptions(headers: Hoster.header(url: url)));
      if (ref.read(userSettingProvider).networkMode.usesAppTransport) {
        dio.httpClientAdapter = await ApiClient.createCompatibleClient();
      }
      final sourceUrl = PixivImageSource.resolve(
        url,
        networkMode: ref.read(userSettingProvider).networkMode,
        pictureSource: ref.read(userSettingProvider).pictureSource,
      );
      await dio.download(sourceUrl, tempFile, deleteOnError: true);
      File file = File(tempFile);
      if (await file.exists()) {
        await ref
            .read(saveStoreProvider)
            .saveToGallery(
              await file.readAsBytes(),
              Illusts(
                user: User(
                  id: detail.user.id,
                  name: replaceAll,
                  profileImageUrls: detail.user.profileImageUrls,
                  isFollowed: detail.user.isFollowed,
                  account: detail.user.account,
                  comment: detail.user.comment,
                ),
                metaPages: [],
                type: '',
                width: 0,
                totalComments: 0,
                series: null,
                totalBookmarks: 0,
                visible: false,
                isMuted: false,
                sanityLevel: 0,
                tags: [],
                caption: '',
                pageCount: 0,
                metaSinglePage: MetaSinglePage(originalImageUrl: ''),
                tools: [],
                height: 0,
                restrict: 0,
                createDate: '',
                id: 0,
                xRestrict: 0,
                imageUrls: ImageUrls(squareMedium: '', medium: '', large: ''),
                title: '',
                isBookmarked: false,
                totalView: 0,
                illustAIType: 1,
              ),
              fileName,
            );
        BotToast.showText(text: I18n.of(context).complete);
      } else {
        BotToast.showText(text: I18n.of(context).failed);
      }
    } catch (e) {
      BotToast.showText(text: I18n.of(context).failed);
    }
  }

  Future<void> _showSaveAvatarDialog() async {
    final ok = await showNovelConfirmDialog(
      context,
      title: I18n.of(context).save_painter_avatar,
      confirmText: I18n.of(context).ok,
    );
    if (ok) await _saveUserC();
  }

  PopupMenuButton<int> _buildPopMenu(BuildContext context) {
    final p = context.novelPalette;
    return PopupMenuButton<int>(
      icon: Icon(Icons.more_horiz_rounded, color: p.textPrimary),
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: p.divider),
      ),
      onSelected: (index) async {
        switch (index) {
          case 0:
            ref
                .read(userStoreProvider(widget.id, null).notifier)
                .follow(needPrivate: true);
            break;
          case 1:
            final ok = await showNovelConfirmDialog(
              context,
              title: '${I18n.of(context).block_user}?',
              confirmText: I18n.of(context).ok,
              danger: true,
            );
            if (ok) {
              await ref
                  .read(muteStoreProvider.notifier)
                  .insertBanUserId(
                    widget.id.toString(),
                    _userState.user?.name ?? '',
                  );
              if (context.mounted) Navigator.of(context).pop();
            }
            break;
          case 2:
            Clipboard.setData(
              ClipboardData(
                text:
                    'painter:${_userState.user?.name ?? ''}\npid:${widget.id}',
              ),
            );
            BotToast.showText(text: I18n.of(context).copied_to_clipboard);
            break;
          case 3:
            Reporter.show(
              context,
              () async => await ref
                  .read(muteStoreProvider.notifier)
                  .insertBanUserId(
                    widget.id.toString(),
                    _userState.user?.name ?? '',
                  ),
            );
            break;
          default:
        }
      },
      itemBuilder: (context) {
        return [
          PopupMenuItem<int>(
            value: 1,
            child: Text(I18n.of(context).block_user),
          ),
          PopupMenuItem<int>(
            value: 2,
            child: Text(I18n.of(context).copymessage),
          ),
          PopupMenuItem<int>(value: 3, child: Text(I18n.of(context).report)),
        ];
      },
    );
  }
}
