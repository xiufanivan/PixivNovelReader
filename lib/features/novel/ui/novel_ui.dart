import 'package:material_ui/material_ui.dart';
import 'package:pixez/core/widgets/user_avatar.dart';
import 'package:pixez/core/widgets/pixiv_image.dart';
import 'package:pixez/data/models/account.dart';
import 'package:pixez/data/models/novel_recom_response.dart';
import 'package:pixez/app/theme/novel_theme.dart';

String novelCountText(int value) {
  if (value >= 100000000) {
    return '${(value / 100000000).toStringAsFixed(1)}亿';
  }
  if (value >= 10000) {
    return '${(value / 10000).toStringAsFixed(1)}万';
  }
  return '$value';
}

String novelLengthText(int value) {
  if (value >= 10000) return '${(value / 10000).toStringAsFixed(1)} 万字';
  return '$value 字';
}

String novelDateText(DateTime time) {
  final local = time.toLocal();
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');
  return '${local.year}.$m.$d';
}

/// 页面顶部标题：小号橘色 eyebrow + 大标题 + 可选右侧操作。
class NovelPageHead extends StatelessWidget {
  final String eyebrow;
  final String title;
  final Widget? trailing;
  final String? subtitle;

  const NovelPageHead({
    super.key,
    required this.eyebrow,
    required this.title,
    this.trailing,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  style: TextStyle(
                    fontSize: 9.5,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.0,
                    color: p.primary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 29,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                    color: p.textPrimary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    subtitle!,
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
        ],
      ),
    );
  }
}

/// 圆形账号入口，点击后跳转对应页面。
class NovelAvatarButton extends StatelessWidget {
  final AccountPersist? account;
  final double size;
  final VoidCallback? onTap;

  const NovelAvatarButton({
    super.key,
    required this.account,
    this.size = 38,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    final child = account != null
        ? PainterAvatar(
            url: account!.userImage,
            id: int.tryParse(account!.userId) ?? 0,
            size: Size(size, size),
          )
        : Icon(Icons.person_outline_rounded, size: 20, color: p.primary);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.primarySoft,
          shape: BoxShape.circle,
          border: Border.all(color: p.divider),
        ),
        child: ClipOval(child: child),
      ),
    );
  }
}

/// 胶囊分段控件：纯色选中态，无阴影。
class NovelPillTabs extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final List<int>? badges;
  final EdgeInsetsGeometry margin;

  const NovelPillTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.badges,
    this.margin = const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
  });

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    return Container(
      margin: margin,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.divider),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  height: 33,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selectedIndex == i ? p.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        labels[i],
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: selectedIndex == i
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: selectedIndex == i
                              ? p.onAccent
                              : p.textSecondary,
                        ),
                      ),
                      if (badges != null &&
                          i < badges!.length &&
                          badges![i] > 0) ...[
                        const SizedBox(width: 4),
                        Container(
                          height: 16,
                          constraints: const BoxConstraints(minWidth: 16),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: selectedIndex == i
                                ? p.onAccent.withValues(alpha: 0.24)
                                : p.primarySoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${badges![i]}',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: selectedIndex == i
                                  ? p.onAccent
                                  : p.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class NovelChip extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final bool selected;

  const NovelChip({
    super.key,
    required this.text,
    this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    final child = Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        color: selected ? p.primarySoft : p.chipBg,
        borderRadius: BorderRadius.circular(999),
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
            color: selected ? p.primary : p.chipText,
          ),
        ),
      ),
    );
    if (onTap == null) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: child,
    );
  }
}

class NovelSectionHead extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const NovelSectionHead({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 16, 2, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: p.textPrimary,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class NovelFlatCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final double radius;

  const NovelFlatCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.margin = const EdgeInsets.only(top: 10),
    this.onTap,
    this.radius = 14,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    final content = Padding(padding: padding, child: child);
    final card = Container(
      margin: margin,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: p.divider),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? content : InkWell(onTap: onTap, child: content),
      ),
    );
    return card;
  }
}

class NovelCover extends StatelessWidget {
  final String url;
  final double width;
  final double height;
  final double radius;

  const NovelCover({
    super.key,
    required this.url,
    this.width = 56,
    this.height = 76,
    this.radius = 10,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: width,
        height: height,
        color: p.chipBg,
        child: url.isEmpty
            ? Icon(Icons.menu_book_outlined, color: p.textSecondary, size: 22)
            : PixivImage(url, width: width, height: height, fit: BoxFit.cover),
      ),
    );
  }
}

class NovelEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const NovelEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 30, 28, 70),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: p.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 30, color: p.primary),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: p.textSecondary),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// 书架各页内使用的紧凑搜索框（扁平胶囊样式）。
class NovelShelfSearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String hintText;
  final EdgeInsetsGeometry margin;

  const NovelShelfSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.hintText,
    this.margin = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        return Container(
          height: 40,
          margin: margin,
          padding: const EdgeInsets.only(left: 12, right: 4),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: p.divider),
          ),
          child: Row(
            children: [
              Icon(Icons.search_rounded, size: 18, color: p.textSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  controller: controller,
                  onChanged: onChanged,
                  textInputAction: TextInputAction.search,
                  textAlignVertical: TextAlignVertical.center,
                  style: TextStyle(fontSize: 13, color: p.textPrimary),
                  cursorColor: p.primary,
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    hintText: hintText,
                    hintStyle: TextStyle(fontSize: 13, color: p.textSecondary),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              if (value.text.isNotEmpty)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    controller.clear();
                    onChanged('');
                  },
                  child: SizedBox(
                    width: 32,
                    height: 32,
                    child: Icon(
                      Icons.close_rounded,
                      size: 17,
                      color: p.textSecondary,
                    ),
                  ),
                )
              else
                const SizedBox(width: 8),
            ],
          ),
        );
      },
    );
  }
}

/// 小说横排卡片：用于收藏、动态、搜索结果、推荐列表。
class NovelBookRow extends StatelessWidget {
  final Novel novel;
  final VoidCallback? onTap;
  final VoidCallback? onAuthorTap;
  final Widget? trailing;
  final String? subtitle;
  final bool showSummary;
  final bool showTags;

  const NovelBookRow({
    super.key,
    required this.novel,
    this.onTap,
    this.onAuthorTap,
    this.trailing,
    this.subtitle,
    this.showSummary = false,
    this.showTags = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    final tags = novel.tags.take(3).toList();
    return RepaintBoundary(
      child: NovelFlatCard(
        onTap: onTap,
        padding: const EdgeInsets.all(10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NovelCover(url: novel.imageUrls.medium, width: 56, height: 78),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          novel.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.35,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                      if (trailing != null) trailing!,
                    ],
                  ),
                  const SizedBox(height: 4),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onAuthorTap,
                    child: Text(
                      subtitle ??
                          '${novel.user.name} · ${novelLengthText(novel.textLength)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: onAuthorTap == null
                            ? p.textSecondary
                            : p.primary,
                      ),
                    ),
                  ),
                  if (showSummary && novel.caption.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      novel.caption.replaceAll(RegExp(r'<[^>]+>'), ' ').trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.45,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                  if (showTags && tags.isNotEmpty) ...[
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        for (final tag in tags) NovelChip(text: '#${tag.name}'),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 顶部圆形图标按钮。
class NovelIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final Color? color;
  final double size;

  const NovelIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.tooltip,
    this.color,
    this.size = 20,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    final button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 38,
        height: 38,
        child: Icon(icon, size: size, color: color ?? p.textPrimary),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

/// 空状态与分组标题之间的统一列表尾部说明。
class NovelListEnd extends StatelessWidget {
  final String text;

  const NovelListEnd(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11.5,
          color: context.novelPalette.textSecondary,
        ),
      ),
    );
  }
}

/// 与当前扁平风格统一的确认弹窗。
Future<bool> showNovelConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  String confirmText = '确定',
  bool danger = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black54,
    builder: (dialogCtx) {
      final p = dialogCtx.novelPalette;
      return Dialog(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 34),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.divider),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: p.textPrimary,
                ),
              ),
              if (message != null && message.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: p.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.of(dialogCtx).pop(false),
                      child: Container(
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p.chipBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '取消',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.of(dialogCtx).pop(true),
                      child: Container(
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: danger ? p.danger : p.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          confirmText,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: danger ? Colors.white : p.onAccent,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return result == true;
}

/// 在「加载中 / 内容 / 空状态 / 错误」之间做平滑淡入淡出。
/// 通过给不同状态传入不同 key 触发过渡；数据刷新但状态不变时不会重复播放。
class NovelFadeSwitcher extends StatelessWidget {
  const NovelFadeSwitcher({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 190),
    this.expand = true,
  });

  final Widget child;
  final Duration duration;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      reverseDuration: const Duration(milliseconds: 140),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        fit: expand ? StackFit.expand : StackFit.loose,
        alignment: Alignment.center,
        children: <Widget>[
          ...previousChildren,
          if (currentChild != null) currentChild,
        ],
      ),
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: child,
    );
  }
}

/// 收藏图标：状态切换时淡入淡出并轻微缩放。
class NovelBookmarkIcon extends StatelessWidget {
  const NovelBookmarkIcon({
    super.key,
    required this.active,
    required this.size,
    required this.activeColor,
    required this.inactiveColor,
  });

  final bool active;
  final double size;
  final Color activeColor;
  final Color inactiveColor;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 160),
      reverseDuration: const Duration(milliseconds: 120),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final scale = Tween<double>(begin: 0.84, end: 1.0).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(scale: scale, child: child),
        );
      },
      child: Icon(
        active ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
        key: ValueKey<bool>(active),
        size: size,
        color: active ? activeColor : inactiveColor,
      ),
    );
  }
}

/// 被其他全屏页面覆盖时冻结 MediaQuery 依赖。
///
/// Overlay 会用 `TickerMode(enabled: false)` 标记离屏路由；此时复用上次的
/// MediaQuery 子树，避免键盘动画等全局 MediaQuery 变化触发离屏页面重建。
class NovelOnstageMediaQuery extends StatefulWidget {
  const NovelOnstageMediaQuery({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  State<NovelOnstageMediaQuery> createState() => _NovelOnstageMediaQueryState();
}

class _NovelOnstageMediaQueryState extends State<NovelOnstageMediaQuery> {
  Widget? _cached;

  @override
  Widget build(BuildContext context) {
    final onstage = TickerMode.valuesOf(context).enabled;
    if (!onstage && _cached != null) {
      return _cached!;
    }
    final media = MediaQuery.of(context);
    _cached = MediaQuery(
      data: media.copyWith(viewInsets: EdgeInsets.zero),
      child: widget.builder(context),
    );
    return _cached!;
  }
}
