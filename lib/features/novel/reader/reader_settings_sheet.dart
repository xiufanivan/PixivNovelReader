import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:pixez/features/novel/reader/novel_reader_prefs.dart';
import 'package:pixez/features/novel/reader/novel_reader_theme.dart';
import 'package:pixez/features/novel/settings/novel_reading_prefs_page.dart';

typedef ReaderSettingsApply = void Function(
  NovelReaderSettings next, {
  bool relayout,
  bool save,
});

class ReaderSettingsSheet extends StatefulWidget {
  final NovelReaderSettings initialSettings;
  final NovelReaderPalette palette;
  final ReaderSettingsApply onApply;

  const ReaderSettingsSheet({
    super.key,
    required this.initialSettings,
    required this.palette,
    required this.onApply,
  });

  @override
  State<ReaderSettingsSheet> createState() => _ReaderSettingsSheetState();
}

class _ReaderSettingsSheetState extends State<ReaderSettingsSheet> {
  static const Duration _relayoutDebounce = Duration(milliseconds: 180);

  late NovelReaderSettings _settings;
  Timer? _relayoutTimer;
  NovelReaderSettings? _pendingRelayout;
  bool _pendingSave = true;

  @override
  void initState() {
    super.initState();
    _settings = widget.initialSettings;
  }

  @override
  void dispose() {
    _relayoutTimer?.cancel();
    final pending = _pendingRelayout;
    final pendingSave = _pendingSave;
    _pendingRelayout = null;
    if (pending != null) {
      // 面板在最后一次排版前被关掉时补一次应用，避免设置停留在本地状态。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onApply(pending, relayout: true, save: pendingSave);
      });
    }
    super.dispose();
  }

  void _apply(
    NovelReaderSettings next, {
    bool relayout = false,
    bool save = true,
  }) {
    if (mounted) {
      setState(() => _settings = next);
    }
    if (relayout) {
      // 连续点按字号等排版项时先更新面板上的数值，停手后再统一重排一次。
      _pendingRelayout = next;
      _pendingSave = save;
      _relayoutTimer?.cancel();
      _relayoutTimer = Timer(_relayoutDebounce, _flushRelayout);
      return;
    }
    if (_pendingRelayout != null) {
      _flushRelayout();
    }
    widget.onApply(next, relayout: false, save: save);
  }

  void _flushRelayout() {
    _relayoutTimer?.cancel();
    _relayoutTimer = null;
    final pending = _pendingRelayout;
    if (pending == null) return;
    final save = _pendingSave;
    _pendingRelayout = null;
    widget.onApply(pending, relayout: true, save: save);
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final ctx = context;
    void apply(
      NovelReaderSettings next, {
      bool relayout = false,
      bool save = true,
    }) {
      _apply(next, relayout: relayout, save: save);
    }

    Future<void> pickPageMode() async {
      final result = await showNovelPageModeDialog(
        ctx,
        paged: _settings.paged,
        background: palette.background,
        surface: palette.surface,
        text: palette.text,
        muted: palette.secondary,
        divider: palette.divider,
        accent: palette.accent,
        onAccent: palette.brightness == Brightness.dark
            ? const Color(0xFF1A0F08)
            : Colors.white,
      );
      if (result == null || result == _settings.paged) return;
      apply(_settings.copyWith(paged: result), relayout: true);
    }

    Future<void> pickPageAnimation() async {
      final result = await showNovelPageAnimationDialog(
        ctx,
        current: _settings.pageAnimation,
        background: palette.background,
        surface: palette.surface,
        text: palette.text,
        muted: palette.secondary,
        divider: palette.divider,
        accent: palette.accent,
      );
      if (result == null || result == _settings.pageAnimation) return;
      apply(_settings.copyWith(pageAnimation: result));
    }

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: palette.secondary,
        ),
      ),
    );

    Widget stepperRow({
      required String title,
      required String value,
      required VoidCallback? onMinus,
      required VoidCallback? onPlus,
    }) {
      Widget btn(IconData icon, VoidCallback? onTap) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: palette.surface,
              shape: BoxShape.circle,
              border: Border.all(color: palette.divider),
            ),
            child: Icon(
              icon,
              size: 17,
              color: onTap == null ? palette.divider : palette.text,
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(fontSize: 13.5, color: palette.text),
              ),
            ),
            btn(Icons.remove_rounded, onMinus),
            SizedBox(
              width: 58,
              child: Text(
                value,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: palette.text,
                ),
              ),
            ),
            btn(Icons.add_rounded, onPlus),
          ],
        ),
      );
    }

    Widget modeRow() {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '翻页方式',
                style: TextStyle(fontSize: 13.5, color: palette.text),
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: pickPageMode,
              child: Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 11),
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _settings.paged
                          ? Icons.menu_book_outlined
                          : Icons.subject_rounded,
                      size: 15,
                      color: palette.accent,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _settings.paged ? '左右翻页' : '上下滚动',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: palette.accent,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: palette.accent,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    Widget pageAnimationRow() {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '翻页动画',
                style: TextStyle(fontSize: 13.5, color: palette.text),
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: pickPageAnimation,
              child: Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 11),
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      novelPageAnimationLabel(_settings.pageAnimation),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: palette.accent,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: palette.accent,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final s = _settings;
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '阅读设置',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: palette.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.of(ctx).pop(),
                    child: SizedBox(
                      width: 32,
                      height: 32,
                      child: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: palette.secondary,
                      ),
                    ),
                  ),
                ],
              ),
              label('排版'),
              modeRow(),
              if (s.paged) ...[
                Divider(height: 1, color: palette.divider),
                pageAnimationRow(),
              ],
              Divider(height: 1, color: palette.divider),
              stepperRow(
                title: '字号',
                value: s.fontSize.toStringAsFixed(0),
                onMinus: s.fontSize > 11
                    ? () => apply(
                        s.copyWith(fontSize: s.fontSize - 1),
                        relayout: true,
                      )
                    : null,
                onPlus: s.fontSize < 28
                    ? () => apply(
                        s.copyWith(fontSize: s.fontSize + 1),
                        relayout: true,
                      )
                    : null,
              ),
              stepperRow(
                title: '行距',
                value: s.lineHeight.toStringAsFixed(1),
                onMinus: s.lineHeight > 1.4
                    ? () => apply(
                        s.copyWith(lineHeight: s.lineHeight - 0.1),
                        relayout: true,
                      )
                    : null,
                onPlus: s.lineHeight < 2.4
                    ? () => apply(
                        s.copyWith(lineHeight: s.lineHeight + 0.1),
                        relayout: true,
                      )
                    : null,
              ),
              stepperRow(
                title: '页边距',
                value: s.margin.toStringAsFixed(0),
                onMinus: s.margin > 10
                    ? () => apply(
                        s.copyWith(margin: s.margin - 2),
                        relayout: true,
                      )
                    : null,
                onPlus: s.margin < 34
                    ? () => apply(
                        s.copyWith(margin: s.margin + 2),
                        relayout: true,
                      )
                    : null,
              ),
              stepperRow(
                title: '段间距',
                value: s.paragraphSpacing.toStringAsFixed(0),
                onMinus: s.paragraphSpacing > 0
                    ? () => apply(
                        s.copyWith(paragraphSpacing: s.paragraphSpacing - 2),
                        relayout: true,
                      )
                    : null,
                onPlus: s.paragraphSpacing < 20
                    ? () => apply(
                        s.copyWith(paragraphSpacing: s.paragraphSpacing + 2),
                        relayout: true,
                      )
                    : null,
              ),
              const SizedBox(height: 6),
              _switchRow(
                palette,
                title: '跟随系统亮度',
                value: s.followSystemBrightness,
                onChanged: (v) => apply(s.copyWith(followSystemBrightness: v)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Icon(
                      Icons.brightness_low_rounded,
                      size: 18,
                      color: palette.secondary,
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(ctx).copyWith(
                          trackHeight: 3,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 7,
                          ),
                          overlayShape: const RoundSliderOverlayShape(
                            overlayRadius: 14,
                          ),
                          activeTrackColor: s.followSystemBrightness
                              ? palette.divider
                              : palette.accent,
                          inactiveTrackColor: palette.divider,
                          disabledActiveTrackColor: palette.divider,
                          disabledInactiveTrackColor: palette.divider,
                          thumbColor: s.followSystemBrightness
                              ? palette.secondary
                              : palette.accent,
                          disabledThumbColor: palette.secondary.withValues(
                            alpha: 0.45,
                          ),
                        ),
                        child: Slider(
                          value: s.brightness.clamp(0.1, 1.0),
                          min: 0.1,
                          max: 1.0,
                          divisions: 18,
                          onChanged: s.followSystemBrightness
                              ? null
                              : (v) => apply(
                                  s.copyWith(
                                    brightness: v,
                                    followSystemBrightness: false,
                                  ),
                                  save: false,
                                ),
                          onChangeEnd: (v) {
                            if (!s.followSystemBrightness) {
                              NovelReaderPrefs.save(_settings);
                            }
                          },
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 42,
                      child: Text(
                        s.followSystemBrightness
                            ? '系统'
                            : '${(s.brightness * 100).round()}%',
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: palette.secondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _switchRow(
                palette,
                title: '屏幕常亮',
                value: s.keepScreenOn,
                onChanged: (v) => apply(s.copyWith(keepScreenOn: v)),
              ),
              _switchRow(
                palette,
                title: '音量键翻页',
                value: s.volumeKeyTurn,
                onChanged: (v) => apply(s.copyWith(volumeKeyTurn: v)),
              ),
              _switchRow(
                palette,
                title: s.paged ? '自动翻页' : '自动滚动',
                value: s.autoScroll,
                onChanged: (v) => apply(s.copyWith(autoScroll: v)),
              ),
              if (s.autoScroll)
                stepperRow(
                  title: '自动速度',
                  value: '${s.autoScrollSpeed.toStringAsFixed(0)}x',
                  onMinus: s.autoScrollSpeed > 1
                      ? () => apply(
                          s.copyWith(autoScrollSpeed: s.autoScrollSpeed - 1),
                        )
                      : null,
                  onPlus: s.autoScrollSpeed < 5
                      ? () => apply(
                          s.copyWith(autoScrollSpeed: s.autoScrollSpeed + 1),
                        )
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _switchRow(
    NovelReaderPalette pal, {
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Material(
      color: Colors.transparent,
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(title, style: TextStyle(fontSize: 14, color: pal.text)),
        value: value,
        activeThumbColor: Colors.white,
        activeTrackColor: pal.accent,
        inactiveThumbColor: Colors.white,
        inactiveTrackColor: pal.divider,
        trackOutlineColor: WidgetStatePropertyAll(pal.divider),
        onChanged: onChanged,
      ),
    );
  }
}
