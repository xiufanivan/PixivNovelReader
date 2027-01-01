/*
 * Copyright (C) 2020. by perol_notsf, All rights reserved
 *
 * This program is free software: you can redistribute it and/or modify it under
 * the terms of the GNU General Public License as published by the Free Software
 * Foundation, either version 3 of the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful, but WITHOUT ANY
 * WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
 * FOR A PARTICULAR PURPOSE.  See the GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License along with
 * this program. If not, see <http://www.gnu.org/licenses/>.
 *
 */

import 'dart:async';
import 'dart:io';

import 'package:bot_toast/bot_toast.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/core/widgets/comment_emoji_text.dart';
import 'package:pixez/core/widgets/user_avatar.dart';
import 'package:pixez/core/widgets/refresh_header.dart';
import 'package:pixez/core/widgets/pixiv_image.dart';
import 'package:pixez/app/leader.dart';
import 'package:pixez/core/exts.dart';
import 'package:pixez/core/i18n.dart';
import 'package:pixez/data/models/comment_response.dart';
import 'package:pixez/data/network/api_client.dart';
import 'package:pixez/features/comment/comment_store.dart';
import 'package:pixez/features/report/report_items_page.dart';
import 'package:pixez/data/stores/mute_store.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez_text_processing/pixez_text_processing.dart';
import 'package:pixez/core/utils/haptic_util.dart';
import 'package:share_plus/share_plus.dart';

enum CommentArtWorkType { ILLUST, NOVEL }

class CommentPage extends ConsumerStatefulWidget {
  final int id;
  final bool isReplay;
  final int? pId;
  final String? name;
  final CommentArtWorkType type;

  const CommentPage({
    Key? key,
    required this.id,
    this.isReplay = false,
    this.pId,
    this.name,
    this.type = CommentArtWorkType.ILLUST,
  }) : super(key: key);

  @override
  _CommentPageState createState() => _CommentPageState();
}

class _CommentPageState extends ConsumerState<CommentPage> {
  late TextEditingController _editController;
  int? parentCommentId;
  String? parentCommentName;
  late EasyRefreshController easyRefreshController;
  late CommentStore _store;

  CommentStoreProvider get _provider =>
      commentStoreProvider(widget.id, widget.pId, widget.isReplay, widget.type);

  List<String> banList = [
    "bb8.news",
    "77k.live",
    "7mm.live",
    "p26w.com",
    "33h.live",
  ];

  late FocusNode _focusNode;
  late FocusNode _inputFocusNode;

  @override
  void initState() {
    super.initState();
    supportTranslate = SupportorPlugin.supportTranslate;
    _focusNode = FocusNode();
    _inputFocusNode = FocusNode()..addListener(_onInputFocusChanged);
    parentCommentId = widget.isReplay ? widget.pId : null;
    parentCommentName = widget.isReplay ? widget.name : null;
    _editController = TextEditingController();
    easyRefreshController = EasyRefreshController(
      controlFinishLoad: true,
      controlFinishRefresh: true,
    );
    _store = ref.read(_provider.notifier);
    _store.controller = easyRefreshController;
    Future.microtask(() => _store.fetch());
    supportTranslateCheck();
  }

  @override
  void dispose() {
    _emojiShowTimer?.cancel();
    _editController.dispose();
    easyRefreshController.dispose();
    _focusNode.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  void _onInputFocusChanged() {
    if (!_inputFocusNode.hasFocus) return;
    _emojiShowTimer?.cancel();
    _emojiShowTimer = null;
    if (_emojiPanelShow && mounted) {
      setState(() => _emojiPanelShow = false);
    }
  }

  bool _emojiPanelShow = false;
  Timer? _emojiShowTimer;

  Widget _buildEmojiPanel(BuildContext context) {
    final p = context.novelPalette;
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.divider, width: 1)),
      ),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: GridView.count(
        crossAxisCount: 6,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        children: [
          for (var i in emojisMap.keys)
            Padding(
              padding: const EdgeInsets.all(4.0),
              child: InkWell(
                onTap: () {
                  String key = i;
                  String text = _editController.text;
                  TextSelection textSelection = _editController.selection;
                  if (!textSelection.isValid) {
                    _editController.text = "${_editController.text}${key}";
                    return;
                  }
                  String newText = text.replaceRange(
                    textSelection.start,
                    textSelection.end,
                    key,
                  );
                  final emojiLength = key.length;
                  _editController.text = newText;
                  _editController.selection = textSelection.copyWith(
                    baseOffset: textSelection.start + emojiLength,
                    extentOffset: textSelection.start + emojiLength,
                  );
                },
                child: Center(
                  child: Image.asset(
                    'assets/emojis/${emojisMap[i]}',
                    width: 30,
                    height: 30,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  bool commentHateByUser(Comment comment, MuteState mute) {
    for (var i in mute.banComments) {
      if (i.commentId == comment.id.toString()) {
        return true;
      }
    }
    for (var i in mute.banUserIds) {
      if (i.userId == comment.user?.id?.toString()) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final commentState = ref.watch(_provider);
    final mute = ref.watch(muteStoreProvider);
    return Listener(
      child: _buildBody(context, commentState, mute),
      behavior: HitTestBehavior.translucent,
      onPointerDown: (value) {
        if (_focusNode.hasFocus) _focusNode.unfocus();
      },
      onPointerMove: (value) {
        if (_focusNode.hasFocus) _focusNode.unfocus();
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    CommentState commentState,
    MuteState mute,
  ) {
    final p = context.novelPalette;
    final comments = commentState.comments
        .where((element) => !commentHateByUser(element, mute))
        .where(
          (element) =>
              banList.where((ban) => element.comment!.contains(ban)).isEmpty,
        )
        .toList();
    return Scaffold(
      backgroundColor: p.background,
      // 由 Scaffold 处理键盘避让；页面本身不依赖 MediaQuery，
      // 键盘动画期间不会触发整页/列表重建。
      resizeToAvoidBottomInset: true,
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
        title: Row(
          children: [
            Text(
              '评论',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
            if (comments.isNotEmpty) ...[
              const SizedBox(width: 7),
              Text(
                '${comments.length}',
                style: TextStyle(fontSize: 11, color: p.textSecondary),
              ),
            ],
          ],
        ),
      ),
      body: Column(
        children: <Widget>[
          Expanded(
            child: EasyRefresh(
              header: PixezDefault.header(context),
              controller: easyRefreshController,
              onRefresh: () => _store.fetch(),
              onLoad: () => _store.next(),
              child: Builder(
                builder: (context) {
                  if (commentState.errorMessage != null) {
                    return _buildMessageState(
                      p,
                      icon: Icons.cloud_off_outlined,
                      title: '评论加载失败',
                      subtitle: '请检查网络或登录状态后重试',
                      onRetry: () => _store.fetch(),
                    );
                  }
                  if (commentState.isEmpty) {
                    return _buildMessageState(
                      p,
                      icon: Icons.chat_bubble_outline_rounded,
                      title: '还没有评论',
                      subtitle: '来发表第一条评论吧',
                    );
                  }
                  if (comments.isEmpty) {
                    return _buildMessageState(
                      p,
                      icon: Icons.chat_bubble_outline_rounded,
                      title: '这里还没有可显示的评论',
                      subtitle: '下拉刷新试试',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    itemCount: comments.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) =>
                        _buildCommentCard(context, comments[index], p),
                  );
                },
              ),
            ),
          ),
          _buildComposer(context, p),
        ],
      ),
    );
  }

  Widget _buildMessageState(
    NovelPalette p, {
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onRetry,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: constraints.maxHeight,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 36, color: p.textSecondary),
                    const SizedBox(height: 10),
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                    if (onRetry != null) ...[
                      const SizedBox(height: 12),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onRetry,
                        child: Container(
                          height: 34,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: p.divider),
                          ),
                          child: Center(
                            widthFactor: 1,
                            child: Text(
                              '重试',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: p.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCommentCard(
    BuildContext context,
    Comment comment,
    NovelPalette p,
  ) {
    final user = comment.user;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          PainterAvatar(
            url: user?.profileImageUrls.medium ?? '',
            id: user?.id ?? 0,
            size: const Size(34, 34),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        user?.name ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    _buildTrailingRow(comment, context),
                  ],
                ),
                if (comment.parentComment?.user != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '回复 @${comment.parentComment!.user!.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: p.primary,
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                if (comment.stamp == null)
                  _buildCommentContent(context, comment)
                else
                  Padding(
                    padding: const EdgeInsets.only(top: 5, bottom: 2),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: PixivImage(
                        comment.stamp!.stamp_url!,
                        height: 96,
                        width: 96,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                if (comment.hasReplies == true)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        Leader.push(
                          context,
                          CommentPage(
                            id: widget.id,
                            isReplay: true,
                            pId: comment.id!,
                            type: widget.type,
                            name: comment.user!.name,
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: p.primarySoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          I18n.of(context).view_replies,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: p.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    comment.date.toString().toShortTime(),
                    style: TextStyle(fontSize: 10.5, color: p.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComposer(BuildContext context, NovelPalette p) {
    return Container(
      color: p.surface,
      child: SafeArea(
        top: false,
        left: false,
        right: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildInputBar(context, p),
            if (_emojiPanelShow) _buildEmojiPanel(context),
          ],
        ),
      ),
    );
  }

  Widget _buildInputBar(BuildContext context, NovelPalette p) {
    final replying = parentCommentName != null;
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.divider, width: 1)),
      ),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (replying)
            Container(
              margin: const EdgeInsets.only(bottom: 7),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: p.primarySoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '回复 @$parentCommentName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: p.primary,
                      ),
                    ),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (widget.isReplay) return;
                      setState(() {
                        parentCommentName = null;
                        parentCommentId = null;
                      });
                    },
                    child: Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: p.primary,
                    ),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  _emojiShowTimer?.cancel();
                  if (_inputFocusNode.hasFocus) {
                    // 键盘正在显示：先收起键盘，等收起后再展示表情面板，
                    // 避免输入栏被键盘和表情面板同时顶起。
                    setState(() => _emojiPanelShow = false);
                    _inputFocusNode.unfocus();
                    _emojiShowTimer = Timer(
                      const Duration(milliseconds: 240),
                      () {
                        _emojiShowTimer = null;
                        if (mounted && !_inputFocusNode.hasFocus) {
                          setState(() => _emojiPanelShow = true);
                        }
                      },
                    );
                    return;
                  }
                  final show = !_emojiPanelShow;
                  setState(() {
                    _emojiPanelShow = show;
                  });
                  if (show) {
                    _inputFocusNode.unfocus();
                  } else {
                    _inputFocusNode.requestFocus();
                  }
                },
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: p.chipBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.emoji_emotions_outlined,
                    size: 20,
                    color: _emojiPanelShow ? p.primary : p.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 38),
                  padding: const EdgeInsets.only(left: 13, right: 4),
                  decoration: BoxDecoration(
                    color: p.chipBg,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _editController,
                          focusNode: _inputFocusNode,
                          maxLength: 140,
                          minLines: 1,
                          maxLines: 4,
                          style: TextStyle(fontSize: 13, color: p.textPrimary),
                          textAlignVertical: TextAlignVertical.center,
                          decoration: InputDecoration(
                            isDense: true,
                            filled: false,
                            counterText: '',
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            focusedErrorBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 9,
                            ),
                            hintText: replying
                                ? '回复 @$parentCommentName'
                                : '说点什么…',
                            hintStyle: TextStyle(
                              fontSize: 12.5,
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _sendComment,
                        child: Container(
                          width: 30,
                          height: 30,
                          margin: const EdgeInsets.only(left: 4, right: 2),
                          decoration: BoxDecoration(
                            color: p.primary,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.arrow_upward_rounded,
                            size: 17,
                            color: p.onAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _sendComment() async {
    final txt = _editController.text.trim();
    if (txt.isEmpty) return;
    final fun1 = BotToast.showLoading();
    try {
      if (banList.where((element) => txt.contains(element)).isEmpty) {
        if (widget.type == CommentArtWorkType.ILLUST) {
          await apiClient.postIllustComment(
            widget.id,
            txt,
            parent_comment_id: parentCommentId,
          );
        } else if (widget.type == CommentArtWorkType.NOVEL) {
          await apiClient.postNovelComment(
            widget.id,
            txt,
            parent_comment_id: parentCommentId,
          );
        }
      }
      if (mounted) {
        _editController.clear();
        if (!widget.isReplay &&
            (parentCommentId != null || parentCommentName != null)) {
          setState(() {
            parentCommentId = null;
            parentCommentName = null;
          });
        }
        HapticUtil.medium();
        _store.fetch();
      }
    } catch (e) {
      BotToast.showText(text: '评论发送失败，请检查登录状态或网络');
    }
    fun1();
  }

  SelectionArea _buildCommentContent(BuildContext context, Comment comment) {
    return SelectionArea(
      focusNode: _focusNode,
      contextMenuBuilder: (context, selectableRegionState) {
        return _buildSelectionMenu(
          selectableRegionState,
          context,
          supportTranslate,
        );
      },
      onSelectionChanged: (value) {
        _selectedText = value?.plainText ?? "";
      },
      child: CommentEmojiText(text: comment.comment ?? ""),
    );
  }

  Widget _buildTrailingRow(Comment comment, BuildContext context) {
    final p = context.novelPalette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!widget.isReplay)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (widget.isReplay) return;
              parentCommentId = comment.id;
              setState(() {
                parentCommentName = comment.user!.name;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: p.primarySoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                I18n.of(context).reply,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: p.primary,
                ),
              ),
            ),
          ),
        if (!widget.isReplay)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              showModalBottomSheet(
                context: context,
                backgroundColor: p.surface,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                builder: (sheetContext) {
                  return SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 36,
                            height: 4,
                            decoration: BoxDecoration(
                              color: p.divider,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _sheetAction(
                            context,
                            sheetContext,
                            p,
                            icon: Icons.block_rounded,
                            label: I18n.of(context).ban,
                            onTap: () async {
                              Navigator.of(sheetContext).pop();
                              await ref
                                  .read(muteStoreProvider.notifier)
                                  .insertComment(comment);
                            },
                          ),
                          const SizedBox(height: 8),
                          _sheetAction(
                            context,
                            sheetContext,
                            p,
                            icon: Icons.flag_outlined,
                            label: I18n.of(context).report,
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              Reporter.show(
                                context,
                                () async => await ref
                                    .read(muteStoreProvider.notifier)
                                    .insertComment(comment),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
            child: Padding(
              padding: const EdgeInsets.only(left: 6, right: 2),
              child: Icon(
                Icons.more_horiz_rounded,
                size: 18,
                color: p.textSecondary,
              ),
            ),
          ),
      ],
    );
  }

  Widget _sheetAction(
    BuildContext context,
    BuildContext sheetContext,
    NovelPalette p, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: p.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.divider),
        ),
        child: Row(
          children: [
            Icon(icon, size: 19, color: p.textSecondary),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool supportTranslate = false;
  String _selectedText = "";

  AdaptiveTextSelectionToolbar _buildSelectionMenu(
    SelectableRegionState editableTextState,
    BuildContext context,
    bool supportTranslate,
  ) {
    final List<ContextMenuButtonItem> buttonItems =
        editableTextState.contextMenuButtonItems;
    if (supportTranslate) {
      buttonItems.insert(
        buttonItems.length,
        ContextMenuButtonItem(
          label: I18n.of(context).translate,
          onPressed: () async {
            final selectionText = _selectedText;
            if (Platform.isIOS) {
              final box = context.findRenderObject() as RenderBox?;
              final pos = box != null
                  ? box.localToGlobal(Offset.zero) & box.size
                  : null;
              SharePlus.instance.share(
                ShareParams(text: selectionText, sharePositionOrigin: pos),
              );
              return;
            }
            await SupportorPlugin.start(selectionText);
            ContextMenuController.removeAny();
          },
        ),
      );
    }
    return AdaptiveTextSelectionToolbar.buttonItems(
      anchors: editableTextState.contextMenuAnchors,
      buttonItems: buttonItems,
    );
  }

  Future<void> supportTranslateCheck() async {
    if (!Platform.isAndroid) return;
    bool results = await SupportorPlugin.processText();
    if (mounted) {
      setState(() {
        supportTranslate = results;
      });
    }
  }
}
