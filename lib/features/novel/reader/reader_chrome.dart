import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:pixez/features/novel/reader/novel_reader_theme.dart';

/// 阅读器上下栏的滑入/滑出与淡入/淡出；只覆盖在正文之上，不改变正文布局。
///
/// 使用显式 [AnimationController] 双向驱动，避免隐式动画在父级重建时
/// 收起方向失效；进入和退出都使用 easeOut 曲线，退出同样清晰可见。
class ReaderChromeReveal extends StatefulWidget {
  const ReaderChromeReveal({
    required this.visible,
    required this.hiddenOffset,
    required this.child,
  });

  final bool visible;
  final Offset hiddenOffset;
  final Widget child;

  @override
  State<ReaderChromeReveal> createState() => ReaderChromeRevealState();
}

class ReaderChromeRevealState extends State<ReaderChromeReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 190),
      reverseDuration: const Duration(milliseconds: 180),
      value: widget.visible ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(covariant ReaderChromeReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible != oldWidget.visible) {
      if (widget.visible) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !widget.visible,
      child: ExcludeSemantics(
        excluding: !widget.visible,
        child: AnimatedBuilder(
          animation: _controller,
          child: widget.child,
          builder: (context, child) {
            final t = Curves.easeOutCubic.transform(_controller.value);
            return Opacity(
              opacity: t.clamp(0.0, 1.0),
              child: FractionalTranslation(
                translation: Offset(
                  widget.hiddenOffset.dx * (1.0 - t),
                  widget.hiddenOffset.dy * (1.0 - t),
                ),
                child: child,
              ),
            );
          },
        ),
      ),
    );
  }
}

class ReaderInfoBar extends StatelessWidget {
  final String title;
  final NovelReaderPalette palette;
  final double bottomPadding;
  final ValueListenable<double> progressListenable;
  final ValueListenable<String> pageListenable;
  final ValueListenable<String> clockListenable;
  final ValueListenable<String> batteryListenable;

  const ReaderInfoBar({
    required this.title,
    required this.palette,
    required this.bottomPadding,
    required this.progressListenable,
    required this.pageListenable,
    required this.clockListenable,
    required this.batteryListenable,
  });

  @override
  Widget build(BuildContext context) {
    final pal = palette;
    return IgnorePointer(
      child: Container(
        color: pal.background,
        padding: EdgeInsets.fromLTRB(12, 5, 12, bottomPadding + 5),
        child: Row(
          children: [
            ValueListenableBuilder<String>(
              valueListenable: batteryListenable,
              builder: (_, value, __) => _infoItem(
                pal,
                icon: Icons.battery_std_rounded,
                text: value.isEmpty ? '--' : value,
              ),
            ),
            const SizedBox(width: 6),
            ValueListenableBuilder<String>(
              valueListenable: clockListenable,
              builder: (_, value, __) => _infoItem(
                pal,
                icon: Icons.schedule_rounded,
                text: value.isEmpty ? '--:--' : value,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: pal.secondary,
                  height: 1.1,
                ),
              ),
            ),
            const SizedBox(width: 8),
            ValueListenableBuilder<String>(
              valueListenable: pageListenable,
              builder: (_, value, __) {
                if (value.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w500,
                      color: pal.secondary,
                      height: 1.1,
                    ),
                  ),
                );
              },
            ),
            ValueListenableBuilder<double>(
              valueListenable: progressListenable,
              builder: (_, value, __) => Text(
                '${(value * 100).round()}%',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: pal.accent,
                  height: 1.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoItem(
    NovelReaderPalette pal, {
    IconData? icon,
    required String text,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 10, color: pal.secondary),
          const SizedBox(width: 2),
        ],
        Text(
          text,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w500,
            color: pal.secondary,
            height: 1.1,
          ),
        ),
      ],
    );
  }
}

class ReaderProgressBar extends StatefulWidget {
  final ValueListenable<double> progressListenable;
  final ValueListenable<String> labelListenable;
  final NovelReaderPalette palette;
  final double bottomPadding;
  final ValueChanged<double> onJump;
  final VoidCallback onToc;
  final VoidCallback onSettings;
  final VoidCallback onSearch;
  final VoidCallback onComments;

  const ReaderProgressBar({
    required this.progressListenable,
    required this.labelListenable,
    required this.palette,
    required this.bottomPadding,
    required this.onJump,
    required this.onToc,
    required this.onSettings,
    required this.onSearch,
    required this.onComments,
  });

  @override
  State<ReaderProgressBar> createState() => _ReaderProgressBarState();
}

class _ReaderProgressBarState extends State<ReaderProgressBar> {
  double? _dragValue;

  String _chapterText(String label, double value) {
    if (_dragValue != null) {
      return '松开跳转到 ${(value * 100).round()}%';
    }
    if (label.isEmpty) return '';
    final parts = label.split(' · ');
    if (parts.length <= 1) return label;
    return parts.last;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: widget.progressListenable,
      builder: (context, progress, _) {
        final value = (_dragValue ?? progress).clamp(0.0, 1.0);
        return ValueListenableBuilder<String>(
          valueListenable: widget.labelListenable,
          builder: (context, label, _) {
            final pal = widget.palette;
            return Container(
              decoration: BoxDecoration(
                color: pal.surface,
                border: Border(top: BorderSide(color: pal.divider, width: 1)),
              ),
              padding: EdgeInsets.only(
                left: 16,
                right: 12,
                top: 8,
                bottom: widget.bottomPadding + 6,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 38,
                        child: Text(
                          '${(value * 100).round()}%',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: pal.accent,
                          ),
                        ),
                      ),
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 4,
                            activeTrackColor: pal.accent,
                            inactiveTrackColor: pal.divider,
                            thumbColor: pal.accent,
                            overlayColor: pal.accent.withValues(alpha: 0.14),
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 8,
                            ),
                            overlayShape: const RoundSliderOverlayShape(
                              overlayRadius: 22,
                            ),
                          ),
                          child: Slider(
                            value: value,
                            min: 0,
                            max: 1,
                            onChanged: (v) {
                              setState(() => _dragValue = v);
                            },
                            onChangeEnd: (v) {
                              setState(() => _dragValue = null);
                              widget.onJump(v);
                            },
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 84,
                        child: Text(
                          _chapterText(label, value),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: pal.secondary,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      _tool(
                        context,
                        icon: Icons.format_list_bulleted_rounded,
                        label: '目录',
                        onTap: widget.onToc,
                      ),
                      _tool(
                        context,
                        icon: Icons.text_fields_rounded,
                        label: '设置',
                        onTap: widget.onSettings,
                      ),
                      _tool(
                        context,
                        icon: Icons.search_rounded,
                        label: '搜索',
                        onTap: widget.onSearch,
                      ),
                      _tool(
                        context,
                        icon: Icons.chat_bubble_outline_rounded,
                        label: '评论',
                        onTap: widget.onComments,
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _tool(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final pal = widget.palette;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 19, color: pal.text),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: pal.secondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
