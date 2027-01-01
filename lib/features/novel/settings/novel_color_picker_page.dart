import 'package:material_ui/material_ui.dart';
import 'package:pixez/app/theme/novel_theme.dart';
/// 简单的 HSV 取色页，用于调整阅读页背景色或文字颜色。
class NovelColorPickerPage extends StatefulWidget {
  final String title;
  final Color initialColor;
  final Color previewBackground;
  final Color previewText;
  final bool pickBackground;
  final List<Color> suggestions;

  const NovelColorPickerPage({
    super.key,
    required this.title,
    required this.initialColor,
    required this.previewBackground,
    required this.previewText,
    required this.pickBackground,
    required this.suggestions,
  });

  @override
  State<NovelColorPickerPage> createState() => _NovelColorPickerPageState();
}

class _NovelColorPickerPageState extends State<NovelColorPickerPage> {
  late HSVColor _hsv;

  @override
  void initState() {
    super.initState();
    _hsv = HSVColor.fromColor(widget.initialColor);
  }

  Color get _color => _hsv.toColor();

  String _hex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    final previewBg = widget.pickBackground ? _color : widget.previewBackground;
    final previewText = widget.pickBackground ? widget.previewText : _color;

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: previewBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '阅读预览',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: previewText,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '这是正文示例文字，调整颜色后可以在这里预览阅读效果。',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.65,
                    color: previewText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Text(
                '当前颜色',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: _color,
                  shape: BoxShape.circle,
                  border: Border.all(color: p.divider),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _hex(_color),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: p.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _slider(
            label: '色相',
            value: _hsv.hue,
            min: 0,
            max: 360,
            onChanged: (v) => setState(() => _hsv = _hsv.withHue(v)),
          ),
          _slider(
            label: '饱和度',
            value: _hsv.saturation,
            min: 0,
            max: 1,
            onChanged: (v) => setState(() => _hsv = _hsv.withSaturation(v)),
          ),
          _slider(
            label: '明度',
            value: _hsv.value,
            min: 0,
            max: 1,
            onChanged: (v) => setState(() => _hsv = _hsv.withValue(v)),
          ),
          const SizedBox(height: 10),
          Text(
            '推荐颜色',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final color in widget.suggestions)
                GestureDetector(
                  onTap: () => setState(() => _hsv = HSVColor.fromColor(color)),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _hex(color) == _hex(_color)
                            ? p.primary
                            : p.divider,
                        width: _hex(color) == _hex(_color) ? 2.5 : 1,
                      ),
                    ),
                    child: _hex(color) == _hex(_color)
                        ? Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: color.computeLuminance() > 0.5
                                ? Colors.black87
                                : Colors.white,
                          )
                        : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).pop(_color),
            child: Container(
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.primary,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '使用这个颜色',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: p.onAccent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _slider({
    required String label,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    final p = context.novelPalette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: p.textSecondary,
            ),
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            activeColor: p.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
