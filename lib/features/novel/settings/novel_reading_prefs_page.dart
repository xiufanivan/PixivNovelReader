import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/data/stores/user_setting.dart';
import 'package:pixez/features/novel/reader/novel_reader_prefs.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/app/theme/novel_theme_store.dart';
import 'package:pixez/features/novel/settings/novel_theme_edit_page.dart';
import 'package:pixez/core/utils/haptic_util.dart';

/// 翻页方式选择弹层：左右翻页 / 上下滚动。
/// 返回 true 表示左右翻页，false 表示上下滚动，null 表示取消。
Future<bool?> showNovelPageModeDialog(
  BuildContext context, {
  required bool paged,
  required Color background,
  required Color surface,
  required Color text,
  required Color muted,
  required Color divider,
  required Color accent,
  required Color onAccent,
}) {
  return showDialog<bool>(
    context: context,
    barrierColor: Colors.black54,
    builder: (dialogCtx) {
      Widget option({
        required bool value,
        required IconData icon,
        required String title,
      }) {
        final selected = paged == value;
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Material(
            color: selected ? accent.withValues(alpha: 0.10) : background,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.of(dialogCtx).pop(value),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected ? accent : divider,
                    width: selected ? 1.4 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? accent.withValues(alpha: 0.16)
                            : surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: divider),
                      ),
                      child: Icon(
                        icon,
                        size: 19,
                        color: selected ? accent : muted,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: text,
                        ),
                      ),
                    ),
                    if (selected)
                      Icon(Icons.check_rounded, size: 20, color: accent),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      return Dialog(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 34),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '翻页方式',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: text,
                      ),
                    ),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.of(dialogCtx).pop(),
                    child: SizedBox(
                      width: 30,
                      height: 30,
                      child: Icon(Icons.close_rounded, size: 19, color: muted),
                    ),
                  ),
                ],
              ),
              option(
                value: true,
                icon: Icons.menu_book_outlined,
                title: '左右翻页',
              ),
              option(value: false, icon: Icons.subject_rounded, title: '上下滚动'),
            ],
          ),
        ),
      );
    },
  );
}

Future<NovelPageAnimation?> showNovelPageAnimationDialog(
  BuildContext context, {
  required NovelPageAnimation current,
  required Color background,
  required Color surface,
  required Color text,
  required Color muted,
  required Color divider,
  required Color accent,
}) {
  const options = <(NovelPageAnimation, IconData)>[
    (NovelPageAnimation.slide, Icons.swipe_left_rounded),
    (NovelPageAnimation.fade, Icons.blur_on_rounded),
    (NovelPageAnimation.none, Icons.bolt_rounded),
  ];
  return showDialog<NovelPageAnimation>(
    context: context,
    barrierColor: Colors.black54,
    builder: (dialogCtx) {
      Widget option(NovelPageAnimation value, IconData icon) {
        final selected = current == value;
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Material(
            color: selected ? accent.withValues(alpha: 0.10) : background,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.of(dialogCtx).pop(value),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected ? accent : divider,
                    width: selected ? 1.4 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? accent.withValues(alpha: 0.16)
                            : surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: divider),
                      ),
                      child: Icon(
                        icon,
                        size: 19,
                        color: selected ? accent : muted,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        novelPageAnimationLabel(value),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: text,
                        ),
                      ),
                    ),
                    if (selected)
                      Icon(Icons.check_rounded, size: 20, color: accent),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      return Dialog(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 34),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '翻页动画',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: text,
                      ),
                    ),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.of(dialogCtx).pop(),
                    child: SizedBox(
                      width: 30,
                      height: 30,
                      child: Icon(Icons.close_rounded, size: 19, color: muted),
                    ),
                  ),
                ],
              ),
              for (final item in options) option(item.$1, item.$2),
            ],
          ),
        ),
      );
    },
  );
}

class NovelReadingPrefsPage extends ConsumerStatefulWidget {
  const NovelReadingPrefsPage({super.key});

  @override
  ConsumerState<NovelReadingPrefsPage> createState() =>
      _NovelReadingPrefsPageState();
}

class _NovelReadingPrefsPageState extends ConsumerState<NovelReadingPrefsPage> {
  NovelReaderSettings? _settings;

  @override
  void initState() {
    super.initState();
    NovelReaderPrefs.load().then((value) {
      if (mounted) setState(() => _settings = value);
    });
  }

  void _apply(NovelReaderSettings next, {bool save = true}) {
    setState(() => _settings = next);
    if (save) NovelReaderPrefs.save(next);
  }

  Future<void> _pickPageMode() async {
    final s = _settings;
    if (s == null) return;
    final p = context.novelPalette;
    final result = await showNovelPageModeDialog(
      context,
      paged: s.paged,
      background: p.background,
      surface: p.surface,
      text: p.textPrimary,
      muted: p.textSecondary,
      divider: p.divider,
      accent: p.primary,
      onAccent: p.onAccent,
    );
    if (result != null && mounted && result != s.paged) {
      HapticUtil.selectionClick();
      _apply(s.copyWith(paged: result));
    }
  }

  Future<void> _pickPageAnimation() async {
    final s = _settings;
    if (s == null) return;
    final p = context.novelPalette;
    final result = await showNovelPageAnimationDialog(
      context,
      current: s.pageAnimation,
      background: p.background,
      surface: p.surface,
      text: p.textPrimary,
      muted: p.textSecondary,
      divider: p.divider,
      accent: p.primary,
    );
    if (result != null && mounted && result != s.pageAnimation) {
      HapticUtil.selectionClick();
      _apply(s.copyWith(pageAnimation: result));
    }
  }

  void _setThemeMode(ThemeMode mode) {
    if (ref.read(userSettingProvider).themeMode == mode) return;
    HapticUtil.selectionClick();
    ref.read(userSettingProvider.notifier).setThemeMode(mode.index);
  }

  @override
  Widget build(BuildContext context) {
    final s = _settings;
    final themeMode = ref.watch(userSettingProvider).themeMode;
    final themeSettings = ref.watch(novelThemeStoreProvider);
    final dayPreset = novelDayPresetFor(themeSettings.dayId);
    final nightPreset = novelNightPresetFor(themeSettings.nightId);
    return Scaffold(
      appBar: AppBar(title: const Text('阅读设置')),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
              children: [
                _label('主题'),
                _themeSelector(themeMode),
                const SizedBox(height: 10),
                _group([
                  _themePresetRow(
                    title: '白天主题',
                    preset: dayPreset,
                    onTap: () => _pushThemeEdit(night: false),
                  ),
                  _themePresetRow(
                    title: '夜间主题',
                    preset: nightPreset,
                    onTap: () => _pushThemeEdit(night: true),
                  ),
                ]),
                _label('翻页与排版'),
                _group([
                  _modeRow(s),
                  if (s.paged) _pageAnimationRow(s),
                  _stepperRow(
                    title: '字号',
                    value: s.fontSize.toStringAsFixed(0),
                    onMinus: s.fontSize > 11
                        ? () => _apply(s.copyWith(fontSize: s.fontSize - 1))
                        : null,
                    onPlus: s.fontSize < 28
                        ? () => _apply(s.copyWith(fontSize: s.fontSize + 1))
                        : null,
                  ),
                  _stepperRow(
                    title: '行距',
                    value: s.lineHeight.toStringAsFixed(1),
                    onMinus: s.lineHeight > 1.4
                        ? () =>
                              _apply(s.copyWith(lineHeight: s.lineHeight - 0.1))
                        : null,
                    onPlus: s.lineHeight < 2.4
                        ? () =>
                              _apply(s.copyWith(lineHeight: s.lineHeight + 0.1))
                        : null,
                  ),
                  _stepperRow(
                    title: '页边距',
                    value: s.margin.toStringAsFixed(0),
                    onMinus: s.margin > 10
                        ? () => _apply(s.copyWith(margin: s.margin - 2))
                        : null,
                    onPlus: s.margin < 34
                        ? () => _apply(s.copyWith(margin: s.margin + 2))
                        : null,
                  ),
                  _stepperRow(
                    title: '段间距',
                    value: s.paragraphSpacing.toStringAsFixed(0),
                    onMinus: s.paragraphSpacing > 0
                        ? () => _apply(
                            s.copyWith(
                              paragraphSpacing: s.paragraphSpacing - 2,
                            ),
                          )
                        : null,
                    onPlus: s.paragraphSpacing < 20
                        ? () => _apply(
                            s.copyWith(
                              paragraphSpacing: s.paragraphSpacing + 2,
                            ),
                          )
                        : null,
                  ),
                ]),
                _label('显示'),
                _group([
                  _switchRow(
                    title: '跟随系统亮度',
                    value: s.followSystemBrightness,
                    onChanged: (v) =>
                        _apply(s.copyWith(followSystemBrightness: v)),
                  ),
                  _brightnessSliderRow(s),
                ]),
                _label('阅读行为'),
                _group([
                  _switchRow(
                    title: '屏幕常亮',
                    value: s.keepScreenOn,
                    onChanged: (v) => _apply(s.copyWith(keepScreenOn: v)),
                  ),
                  _switchRow(
                    title: '音量键翻页',
                    value: s.volumeKeyTurn,
                    onChanged: (v) => _apply(s.copyWith(volumeKeyTurn: v)),
                  ),
                  _switchRow(
                    title: s.paged ? '自动翻页' : '自动滚动',
                    value: s.autoScroll,
                    onChanged: (v) => _apply(s.copyWith(autoScroll: v)),
                  ),
                  if (s.autoScroll)
                    _stepperRow(
                      title: '自动速度',
                      value: '${s.autoScrollSpeed.toStringAsFixed(0)}x',
                      onMinus: s.autoScrollSpeed > 1
                          ? () => _apply(
                              s.copyWith(
                                autoScrollSpeed: s.autoScrollSpeed - 1,
                              ),
                            )
                          : null,
                      onPlus: s.autoScrollSpeed < 5
                          ? () => _apply(
                              s.copyWith(
                                autoScrollSpeed: s.autoScrollSpeed + 1,
                              ),
                            )
                          : null,
                    ),
                ]),
              ],
            ),
    );
  }

  void _pushThemeEdit({required bool night}) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => NovelThemeEditPage(night: night)));
  }

  Widget _themePresetRow({
    required String title,
    required NovelThemePreset preset,
    required VoidCallback onTap,
  }) {
    final p = context.novelPalette;
    final c = preset.palette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: c.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.divider),
              ),
              child: Center(
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: c.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 11),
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
                  const SizedBox(height: 2),
                  Text(
                    preset.name,
                    style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 20, color: p.textSecondary),
          ],
        ),
      ),
    );
  }

  Widget _themeSelector(ThemeMode current) {
    final p = context.novelPalette;
    final modes = <(ThemeMode, String, IconData)>[
      (ThemeMode.light, '白天', Icons.wb_sunny_outlined),
      (ThemeMode.dark, '夜间', Icons.nightlight_round),
      (ThemeMode.system, '跟随系统', Icons.brightness_auto_rounded),
    ];
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.divider),
      ),
      child: Row(
        children: [
          for (final mode in modes)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _setThemeMode(mode.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: current == mode.$1 ? p.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        mode.$3,
                        size: 15,
                        color: current == mode.$1
                            ? p.onAccent
                            : p.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        mode.$2,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: current == mode.$1
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: current == mode.$1
                              ? p.onAccent
                              : p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 16, 2, 8),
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

  Widget _group(List<Widget> children) {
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
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1)
              Divider(height: 1, thickness: 1, color: p.divider),
          ],
        ],
      ),
    );
  }

  Widget _modeRow(NovelReaderSettings s) {
    final p = context.novelPalette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '翻页方式',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _pickPageMode,
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 11),
              decoration: BoxDecoration(
                color: p.primarySoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    s.paged ? Icons.menu_book_outlined : Icons.subject_rounded,
                    size: 15,
                    color: p.primary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    s.paged ? '左右翻页' : '上下滚动',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.primary,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: p.primary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pageAnimationRow(NovelReaderSettings s) {
    final p = context.novelPalette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '翻页动画',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _pickPageAnimation,
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 11),
              decoration: BoxDecoration(
                color: p.primarySoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    novelPageAnimationLabel(s.pageAnimation),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.primary,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: p.primary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepperRow({
    required String title,
    required String value,
    VoidCallback? onMinus,
    VoidCallback? onPlus,
  }) {
    final p = context.novelPalette;
    Widget button(IconData icon, VoidCallback? onTap) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: p.chipBg, shape: BoxShape.circle),
          child: Icon(
            icon,
            size: 16,
            color: onTap == null ? p.divider : p.textPrimary,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
          ),
          button(Icons.remove_rounded, onMinus),
          SizedBox(
            width: 58,
            child: Text(
              value,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
          ),
          button(Icons.add_rounded, onPlus),
        ],
      ),
    );
  }

  Widget _brightnessSliderRow(NovelReaderSettings s) {
    final p = context.novelPalette;
    final disabled = s.followSystemBrightness;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
      child: Row(
        children: [
          Icon(Icons.brightness_low_rounded, size: 18, color: p.textSecondary),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                activeTrackColor: disabled ? p.divider : p.primary,
                inactiveTrackColor: p.divider,
                disabledActiveTrackColor: p.divider,
                disabledInactiveTrackColor: p.divider,
                thumbColor: disabled ? p.textSecondary : p.primary,
                disabledThumbColor: p.textSecondary.withValues(alpha: 0.45),
              ),
              child: Slider(
                value: s.brightness.clamp(0.1, 1.0),
                min: 0.1,
                max: 1.0,
                divisions: 18,
                onChanged: disabled
                    ? null
                    : (v) => _apply(
                        s.copyWith(
                          brightness: v,
                          followSystemBrightness: false,
                        ),
                        save: false,
                      ),
                onChangeEnd: (v) {
                  if (!disabled && _settings != null) {
                    NovelReaderPrefs.save(_settings!);
                  }
                },
              ),
            ),
          ),
          SizedBox(
            width: 42,
            child: Text(
              disabled ? '系统' : '${(s.brightness * 100).round()}%',
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: p.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _switchRow({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final p = context.novelPalette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: Colors.white,
            activeTrackColor: p.primary,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: p.progressTrack,
            onChanged: (v) {
              HapticUtil.selectionClick();
              onChanged(v);
            },
          ),
        ],
      ),
    );
  }
}
