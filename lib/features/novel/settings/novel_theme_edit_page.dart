import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/app/theme/novel_theme_store.dart';
import 'package:pixez/features/novel/settings/novel_color_picker_page.dart';
import 'package:pixez/core/utils/haptic_util.dart';
/// 编辑白天或夜间主题的配色方案。
class NovelThemeEditPage extends ConsumerWidget {
  final bool night;

  const NovelThemeEditPage({super.key, required this.night});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.novelPalette;
    final settings = ref.watch(novelThemeStoreProvider);
    final presets = night ? novelNightThemePresets : novelDayThemePresets;
    final selectedId = night ? settings.nightId : settings.dayId;
    final selected = night
        ? novelNightPresetFor(selectedId)
        : novelDayPresetFor(selectedId);
    final readerBg = settings.readerBackgroundFor(night);
    final readerText = settings.readerTextFor(night);
    final effectiveBg = readerBg ?? selected.palette.background;
    final effectiveText = readerText ?? selected.palette.textPrimary;

    return Scaffold(
      appBar: AppBar(title: Text(night ? '夜间主题' : '白天主题')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            '预览',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          _PreviewCard(
            preset: selected,
            background: effectiveBg,
            text: effectiveText,
          ),
          const SizedBox(height: 20),
          Text(
            '配色方案',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          for (final preset in presets)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _PresetTile(
                preset: preset,
                selected: preset.id == selectedId,
                onTap: () {
                  HapticUtil.selectionClick();
                  if (night) {
                    ref
                        .read(novelThemeStoreProvider.notifier)
                        .setNightPreset(preset.id);
                  } else {
                    ref
                        .read(novelThemeStoreProvider.notifier)
                        .setDayPreset(preset.id);
                  }
                },
              ),
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                '阅读页',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: p.textSecondary,
                ),
              ),
              const Spacer(),
              if (readerBg != null || readerText != null)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticUtil.selectionClick();
                    ref
                        .read(novelThemeStoreProvider.notifier)
                        .resetReaderColors(night: night);
                  },
                  child: Text(
                    '恢复跟随主题',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.primary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          _ColorRow(
            title: '背景颜色',
            color: effectiveBg,
            custom: readerBg != null,
            onTap: () => _pickReaderColor(
              context,
              ref,
              pickBackground: true,
              initial: effectiveBg,
              previewBackground: effectiveBg,
              previewText: effectiveText,
            ),
          ),
          const SizedBox(height: 8),
          _ColorRow(
            title: '文字颜色',
            color: effectiveText,
            custom: readerText != null,
            onTap: () => _pickReaderColor(
              context,
              ref,
              pickBackground: false,
              initial: effectiveText,
              previewBackground: effectiveBg,
              previewText: effectiveText,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickReaderColor(
    BuildContext context,
    WidgetRef ref, {
    required bool pickBackground,
    required Color initial,
    required Color previewBackground,
    required Color previewText,
  }) async {
    final suggestions = pickBackground
        ? (night
              ? const [
                  Color(0xFF121211),
                  Color(0xFF000000),
                  Color(0xFF0E141B),
                  Color(0xFF0E1511),
                  Color(0xFF14111A),
                  Color(0xFF1C1C1C),
                ]
              : const [
                  Color(0xFFF7F6F2),
                  Color(0xFFFFFFFF),
                  Color(0xFFF6F1E4),
                  Color(0xFFF1F5F9),
                  Color(0xFFF1F6F2),
                  Color(0xFFFBF4F5),
                  Color(0xFFEFEFEF),
                ])
        : (night
              ? const [
                  Color(0xFFF3F1EC),
                  Color(0xFFD6D2C9),
                  Color(0xFFE8EEF5),
                  Color(0xFFC8D8CC),
                  Color(0xFFB8B2A8),
                  Color(0xFF9E9E9E),
                ]
              : const [
                  Color(0xFF1F2321),
                  Color(0xFF111111),
                  Color(0xFF2B2B2B),
                  Color(0xFF4A3F35),
                  Color(0xFF1B2430),
                  Color(0xFF333333),
                ]);
    final result = await Navigator.of(context).push<Color>(
      MaterialPageRoute(
        builder: (_) => NovelColorPickerPage(
          title: pickBackground ? '阅读背景' : '文字颜色',
          initialColor: initial,
          previewBackground: previewBackground,
          previewText: previewText,
          pickBackground: pickBackground,
          suggestions: suggestions,
        ),
      ),
    );
    if (result == null || !context.mounted) return;
    HapticUtil.selectionClick();
    final notifier = ref.read(novelThemeStoreProvider.notifier);
    if (pickBackground) {
      await notifier.setReaderBackground(night: night, color: result);
    } else {
      await notifier.setReaderText(night: night, color: result);
    }
  }
}

class _ColorRow extends StatelessWidget {
  final String title;
  final Color color;
  final bool custom;
  final VoidCallback onTap;

  const _ColorRow({
    required this.title,
    required this.color,
    required this.custom,
    required this.onTap,
  });

  String get _hex {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.divider),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.divider),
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
                  const SizedBox(height: 2),
                  Text(
                    custom ? '自定义 $_hex' : '跟随主题 · $_hex',
                    style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                size: 20, color: p.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  final NovelThemePreset preset;
  final Color background;
  final Color text;

  const _PreviewCard({
    required this.preset,
    required this.background,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final c = preset.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '章节标题 · ${preset.name}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '这是一段示例正文，用来预览当前配色的阅读效果。文字保持清晰，长时间阅读也不刺眼。',
            style: TextStyle(
              fontSize: 13,
              height: 1.65,
              color: text,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.primary,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '主按钮',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: c.onAccent,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: c.divider),
                ),
                child: Text(
                  '次要文字',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: c.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.primarySoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '标签',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: c.primary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PresetTile extends StatelessWidget {
  final NovelThemePreset preset;
  final bool selected;
  final VoidCallback onTap;

  const _PresetTile({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    final c = preset.palette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? p.primary : p.divider,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: c.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.divider),
              ),
              child: Center(
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: c.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    preset.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, size: 21, color: p.primary)
            else
              Icon(Icons.circle_outlined, size: 21, color: p.divider),
          ],
        ),
      ),
    );
  }
}
