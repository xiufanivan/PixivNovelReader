import 'package:material_ui/material_ui.dart';
import 'package:pixez/app/theme/novel_theme.dart';
/// 阅读器配色，与 App 全局的日间「暖纸橘光」/ 夜间「深夜炭火」保持一致。
class NovelReaderPalette {
  final Color background;
  final Color surface;
  final Color text;
  final Color heading;
  final Color secondary;
  final Color divider;
  final Color accent;
  final Color accentAlt;
  final Brightness brightness;

  const NovelReaderPalette({
    required this.background,
    required this.surface,
    required this.text,
    required this.heading,
    required this.secondary,
    required this.divider,
    required this.accent,
    required this.accentAlt,
    required this.brightness,
  });

  /// 日间：与 App 日间主题「暖纸橘光」同色。
  static const white = NovelReaderPalette(
    background: Color(0xFFF7F6F2),
    surface: Color(0xFFFFFFFF),
    text: Color(0xFF1F2321),
    heading: Color(0xFF1F2321),
    secondary: Color(0xFF68706B),
    divider: Color(0xFFE7E4DD),
    accent: Color(0xFFD2460A),
    accentAlt: Color(0xFFE88652),
    brightness: Brightness.light,
  );

  /// 夜间：与 App 夜间主题「深夜炭火」同色。
  static const dark = NovelReaderPalette(
    background: Color(0xFF121211),
    surface: Color(0xFF1B1B19),
    text: Color(0xFFD6D2C9),
    heading: Color(0xFFF3F1EC),
    secondary: Color(0xFFA6A39B),
    divider: Color(0xFF2C2B27),
    accent: Color(0xFFD6824C),
    accentAlt: Color(0xFFE3B47C),
    brightness: Brightness.dark,
  );

  static NovelReaderPalette forBrightness(Brightness brightness) {
    return brightness == Brightness.dark ? dark : white;
  }

  /// 跟随 App 当前（含自定义）主题配色，允许单独覆盖阅读页背景与文字颜色。
  static NovelReaderPalette fromNovelPalette(
    NovelPalette p, {
    Color? background,
    Color? text,
  }) {
    final bg = background ?? p.background;
    final fg = text ?? p.textPrimary;
    return NovelReaderPalette(
      background: bg,
      surface: background != null ? background : p.surface,
      text: fg,
      heading: fg,
      secondary: p.textSecondary,
      divider: p.divider,
      accent: p.primary,
      accentAlt: p.primary,
      brightness: p.isNight ? Brightness.dark : Brightness.light,
    );
  }
}
