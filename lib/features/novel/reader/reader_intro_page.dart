import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/app/leader.dart';
import 'package:pixez/core/i18n.dart';
import 'package:pixez/core/widgets/pixiv_image.dart';
import 'package:pixez/core/widgets/selectable_html.dart';
import 'package:pixez/core/widgets/user_avatar.dart';
import 'package:pixez/data/models/ban_tag.dart';
import 'package:pixez/data/models/novel_recom_response.dart';
import 'package:pixez/data/stores/mute_store.dart';
import 'package:pixez/features/novel/author/novel_users_page.dart';
import 'package:pixez/features/novel/reader/novel_reader_theme.dart';
import 'package:pixez/features/novel/search/novel_result_page.dart';
import 'package:pixez/features/novel/series/novel_series_page.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';

/// 阅读器介绍页（封面、标题、作者、标签、简介与轻点翻页）。
class ReaderIntroPage extends StatefulWidget {
  final Novel novel;
  final NovelReaderPalette palette;
  final double stableTop;
  final double stableBottom;
  final VoidCallback onPrevPage;
  final VoidCallback onNextPage;
  final VoidCallback onToggleChrome;
  final ValueChanged<String> onSelectionChanged;
  final Widget Function(BuildContext, SelectableRegionState) contextMenuBuilder;

  const ReaderIntroPage({
    super.key,
    required this.novel,
    required this.palette,
    required this.stableTop,
    required this.stableBottom,
    required this.onPrevPage,
    required this.onNextPage,
    required this.onToggleChrome,
    required this.onSelectionChanged,
    required this.contextMenuBuilder,
  });

  @override
  State<ReaderIntroPage> createState() => _ReaderIntroPageState();
}

class _ReaderIntroPageState extends State<ReaderIntroPage> {
  Offset? _pointerDown;
  DateTime? _pointerDownAt;
  bool _suppressNextTap = false;

  void _onPointerDown(PointerDownEvent event) {
    _pointerDown = event.localPosition;
    _pointerDownAt = DateTime.now();
  }

  bool _isTap(PointerUpEvent event) {
    final suppressed = _suppressNextTap;
    _suppressNextTap = false;
    final down = _pointerDown;
    final at = _pointerDownAt;
    _pointerDown = null;
    _pointerDownAt = null;
    if (suppressed || down == null || at == null) return false;
    final moved = (event.localPosition - down).distance;
    final elapsed = DateTime.now().difference(at).inMilliseconds;
    return moved < 14 && elapsed < 420;
  }

  @override
  Widget build(BuildContext context) {
    final pal = widget.palette;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onPointerDown,
      onPointerUp: (event) {
        if (!_isTap(event)) return;
        final w = MediaQuery.sizeOf(context).width;
        final x = event.localPosition.dx;
        if (x < w * 0.3) {
          widget.onPrevPage();
        } else if (x > w * 0.7) {
          widget.onNextPage();
        } else {
          widget.onToggleChrome();
        }
      },
      child: SingleChildScrollView(
        padding: EdgeInsets.only(bottom: widget.stableBottom + 46),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ReaderIntroHeader(
              novel: widget.novel,
              palette: pal,
              stableTop: widget.stableTop,
              onSelectionChanged: widget.onSelectionChanged,
              onInteractivePointerDown: () {
                _suppressNextTap = true;
              },
              contextMenuBuilder: widget.contextMenuBuilder,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                '向左滑或点击屏幕右侧继续阅读',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: pal.secondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 介绍页头部，同时复用于滚动模式正文顶部的作品信息区。
class ReaderIntroHeader extends ConsumerWidget {
  final Novel novel;
  final NovelReaderPalette palette;
  final double stableTop;
  final ValueChanged<String> onSelectionChanged;
  final Widget Function(BuildContext, SelectableRegionState) contextMenuBuilder;
  final VoidCallback? onInteractivePointerDown;

  const ReaderIntroHeader({
    super.key,
    required this.novel,
    required this.palette,
    required this.stableTop,
    required this.onSelectionChanged,
    required this.contextMenuBuilder,
    this.onInteractivePointerDown,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = palette;
    final novel = this.novel;
    final hasSeries = novel.series.id != null;
    final tags = novel.tags;
    final caption = novel.caption.trim();
    return Padding(
      padding: EdgeInsets.only(top: stableTop + 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 116,
              height: 162,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: pal.divider, width: 1),
              ),
              clipBehavior: Clip.antiAlias,
              child: PixivImage(
                novel.imageUrls.medium,
                width: 116,
                height: 162,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Text(
              novel.title,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                height: 1.3,
                color: pal.heading,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (_) => onInteractivePointerDown?.call(),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  Leader.push(context, NovelUsersPage(id: novel.user.id));
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PainterAvatar(
                      url: novel.user.profileImageUrls.medium,
                      id: novel.user.id,
                      size: const Size(22, 22),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      novel.user.name,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: pal.secondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              '发布于 ${_formatPublishDate(novel.createDate)}',
              style: TextStyle(fontSize: 11, color: pal.secondary),
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                _headerStat(
                  pal,
                  Icons.bookmark_border_rounded,
                  '${novelCountText(novel.totalBookmarks)} 收藏',
                ),
                _headerStat(
                  pal,
                  Icons.visibility_outlined,
                  '${novelCountText(novel.totalView)} 浏览',
                ),
                if (novel.textLength > 0)
                  _headerStat(
                    pal,
                    Icons.notes_rounded,
                    novelLengthText(novel.textLength),
                  ),
              ],
            ),
          ),
          if (hasSeries)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (_) => onInteractivePointerDown?.call(),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    Leader.push(context, NovelSeriesPage(novel.series.id!));
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: pal.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: pal.divider),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.auto_stories_outlined,
                          size: 18,
                          color: pal.accent,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '收录于系列',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: pal.secondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                novel.series.title ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: pal.heading,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: pal.secondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (tags.isNotEmpty || novel.NovelAIType == 2)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (novel.NovelAIType == 2) _headerTag(pal, 'AI 生成'),
                  for (final f in tags)
                    _headerTag(
                      pal,
                      '#${(f.translatedName?.isNotEmpty == true) ? f.translatedName! : f.name}',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => NovelResultPage(
                              word: f.name,
                              translatedName: f.translatedName ?? '',
                            ),
                          ),
                        );
                      },
                      onLongPress: () => _longPressTag(context, ref, f),
                      onPointerDown: onInteractivePointerDown,
                    ),
                ],
              ),
            ),
          if (caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Container(
                padding: const EdgeInsets.fromLTRB(15, 13, 15, 14),
                decoration: BoxDecoration(
                  color: pal.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: pal.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '简介',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: pal.heading,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectionArea(
                      onSelectionChanged: (value) {
                        onSelectionChanged(value?.plainText ?? '');
                      },
                      contextMenuBuilder: (ctx, editableTextState) =>
                          contextMenuBuilder(ctx, editableTextState),
                      child: SelectableHtml(data: caption),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _formatPublishDate(DateTime date) {
    final local = date.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day';
  }

  Widget _headerStat(NovelReaderPalette pal, IconData icon, String text) {
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: pal.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: pal.secondary),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: pal.secondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerTag(
    NovelReaderPalette pal,
    String text, {
    VoidCallback? onTap,
    VoidCallback? onLongPress,
    VoidCallback? onPointerDown,
  }) {
    final content = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: pal.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: pal.divider),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: pal.secondary,
            ),
          ),
        ),
      ),
    );
    if (onTap == null || onPointerDown == null) return content;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => onPointerDown(),
      child: content,
    );
  }

  Future<void> _longPressTag(BuildContext context, WidgetRef ref, Tag f) async {
    switch (await showDialog(
      context: context,
      builder: (BuildContext context) {
        return SimpleDialog(
          title: Text(f.name),
          children: [
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 0),
              child: Text(I18n.of(context).ban),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, 2),
              child: Text(I18n.of(context).copy),
            ),
          ],
        );
      },
    )) {
      case 0:
        await ref
            .read(muteStoreProvider.notifier)
            .insertBanTag(
              BanTagPersist(
                name: f.name,
                translateName: f.translatedName ?? "",
              ),
            );
        if (context.mounted) Navigator.of(context).pop();
        break;
      case 2:
        await Clipboard.setData(ClipboardData(text: f.name));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 1),
              content: Text(I18n.of(context).copied_to_clipboard),
            ),
          );
        }
        break;
    }
  }
}
