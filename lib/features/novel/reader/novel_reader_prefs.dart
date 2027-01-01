import 'package:shared_preferences/shared_preferences.dart';

String novelPageAnimationLabel(NovelPageAnimation value) {
  switch (value) {
    case NovelPageAnimation.slide:
      return '平移';
    case NovelPageAnimation.fade:
      return '淡入';
    case NovelPageAnimation.none:
      return '无动画';
  }
}

enum NovelPageAnimation {
  slide('slide'),
  fade('fade'),
  none('none');

  const NovelPageAnimation(this.code);

  final String code;

  static NovelPageAnimation fromCode(String? code) {
    for (final value in values) {
      if (value.code == code) return value;
    }
    return NovelPageAnimation.slide;
  }
}

class NovelReaderSettings {
  final bool paged;
  final double fontSize;
  final double lineHeight;
  final double margin;
  final double paragraphSpacing;
  final bool keepScreenOn;
  final bool volumeKeyTurn;
  final NovelPageAnimation pageAnimation;
  final bool autoScroll;
  final double autoScrollSpeed;
  final double brightness;
  final bool followSystemBrightness;

  const NovelReaderSettings({
    this.paged = true,
    this.fontSize = 16,
    this.lineHeight = 1.9,
    this.margin = 18,
    this.paragraphSpacing = 8,
    this.keepScreenOn = true,
    this.volumeKeyTurn = false,
    this.pageAnimation = NovelPageAnimation.slide,
    this.autoScroll = false,
    this.autoScrollSpeed = 2,
    this.brightness = 1,
    this.followSystemBrightness = true,
  });

  NovelReaderSettings copyWith({
    bool? paged,
    double? fontSize,
    double? lineHeight,
    double? margin,
    double? paragraphSpacing,
    bool? keepScreenOn,
    bool? volumeKeyTurn,
    NovelPageAnimation? pageAnimation,
    bool? autoScroll,
    double? autoScrollSpeed,
    double? brightness,
    bool? followSystemBrightness,
  }) {
    return NovelReaderSettings(
      paged: paged ?? this.paged,
      fontSize: fontSize ?? this.fontSize,
      lineHeight: lineHeight ?? this.lineHeight,
      margin: margin ?? this.margin,
      paragraphSpacing: paragraphSpacing ?? this.paragraphSpacing,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
      volumeKeyTurn: volumeKeyTurn ?? this.volumeKeyTurn,
      pageAnimation: pageAnimation ?? this.pageAnimation,
      autoScroll: autoScroll ?? this.autoScroll,
      autoScrollSpeed: autoScrollSpeed ?? this.autoScrollSpeed,
      brightness: brightness ?? this.brightness,
      followSystemBrightness:
          followSystemBrightness ?? this.followSystemBrightness,
    );
  }
}

class NovelReaderPrefs {
  static const _kPaged = 'novel_reader_paged';
  static const _kFontSize = 'novel_reader_font_size';
  static const _kLineHeight = 'novel_reader_line_height';
  static const _kMargin = 'novel_reader_margin';
  static const _kParagraphSpacing = 'novel_reader_paragraph_spacing';
  static const _kKeepScreenOn = 'novel_reader_keep_screen_on';
  static const _kVolumeKeyTurn = 'novel_reader_volume_key_turn';
  static const _kPageAnimation = 'novel_reader_page_animation';
  static const _kAutoScroll = 'novel_reader_auto_scroll';
  static const _kAutoScrollSpeed = 'novel_reader_auto_scroll_speed';
  static const _kBrightness = 'novel_reader_brightness';
  static const _kFollowSystemBrightness =
      'novel_reader_follow_system_brightness';

  static Future<NovelReaderSettings> load({
    double fallbackFontSize = 16,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    return NovelReaderSettings(
      paged: prefs.getBool(_kPaged) ?? true,
      fontSize: (prefs.getDouble(_kFontSize) ?? fallbackFontSize).clamp(10, 30),
      lineHeight: (prefs.getDouble(_kLineHeight) ?? 1.9).clamp(1.3, 2.6),
      margin: (prefs.getDouble(_kMargin) ?? 18).clamp(8, 40),
      paragraphSpacing: (prefs.getDouble(_kParagraphSpacing) ?? 8).clamp(0, 28),
      keepScreenOn: prefs.getBool(_kKeepScreenOn) ?? true,
      volumeKeyTurn: prefs.getBool(_kVolumeKeyTurn) ?? false,
      pageAnimation: NovelPageAnimation.fromCode(
        prefs.getString(_kPageAnimation),
      ),
      autoScroll: prefs.getBool(_kAutoScroll) ?? false,
      autoScrollSpeed: (prefs.getDouble(_kAutoScrollSpeed) ?? 2).clamp(1, 5),
      brightness: (prefs.getDouble(_kBrightness) ?? 1).clamp(0.1, 1),
      followSystemBrightness: prefs.getBool(_kFollowSystemBrightness) ?? true,
    );
  }

  static Future<void> save(NovelReaderSettings s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPaged, s.paged);
    await prefs.setDouble(_kFontSize, s.fontSize);
    await prefs.setDouble(_kLineHeight, s.lineHeight);
    await prefs.setDouble(_kMargin, s.margin);
    await prefs.setDouble(_kParagraphSpacing, s.paragraphSpacing);
    await prefs.setBool(_kKeepScreenOn, s.keepScreenOn);
    await prefs.setBool(_kVolumeKeyTurn, s.volumeKeyTurn);
    await prefs.setString(_kPageAnimation, s.pageAnimation.code);
    await prefs.setBool(_kAutoScroll, s.autoScroll);
    await prefs.setDouble(_kAutoScrollSpeed, s.autoScrollSpeed);
    await prefs.setDouble(_kBrightness, s.brightness);
    await prefs.setBool(_kFollowSystemBrightness, s.followSystemBrightness);
  }
}
