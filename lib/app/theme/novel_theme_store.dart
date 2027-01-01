import 'package:material_ui/material_ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pixez/app/theme/novel_theme.dart';

/// 一套可选的日间/夜间配色方案。
class NovelThemePreset {
  final String id;
  final String name;
  final String description;
  final NovelPalette palette;

  const NovelThemePreset({
    required this.id,
    required this.name,
    required this.description,
    required this.palette,
  });
}

class NovelThemeSettings {
  final String dayId;
  final String nightId;
  final Color? dayReaderBackground;
  final Color? dayReaderText;
  final Color? nightReaderBackground;
  final Color? nightReaderText;
  final bool initialized;

  const NovelThemeSettings({
    this.dayId = 'warm_paper',
    this.nightId = 'charcoal',
    this.dayReaderBackground,
    this.dayReaderText,
    this.nightReaderBackground,
    this.nightReaderText,
    this.initialized = false,
  });

  Color? readerBackgroundFor(bool night) =>
      night ? nightReaderBackground : dayReaderBackground;

  Color? readerTextFor(bool night) => night ? nightReaderText : dayReaderText;

  NovelThemeSettings copyWith({
    String? dayId,
    String? nightId,
    Color? dayReaderBackground,
    Color? dayReaderText,
    Color? nightReaderBackground,
    Color? nightReaderText,
    bool clearDayReader = false,
    bool clearNightReader = false,
    bool? initialized,
  }) {
    return NovelThemeSettings(
      dayId: dayId ?? this.dayId,
      nightId: nightId ?? this.nightId,
      dayReaderBackground: clearDayReader
          ? null
          : (dayReaderBackground ?? this.dayReaderBackground),
      dayReaderText: clearDayReader
          ? null
          : (dayReaderText ?? this.dayReaderText),
      nightReaderBackground: clearNightReader
          ? null
          : (nightReaderBackground ?? this.nightReaderBackground),
      nightReaderText: clearNightReader
          ? null
          : (nightReaderText ?? this.nightReaderText),
      initialized: initialized ?? this.initialized,
    );
  }
}

NovelPalette _buildPalette({
  required bool isNight,
  required Color background,
  required Color surface,
  required Color primary,
  required Color secondary,
  required Color textPrimary,
  required Color textSecondary,
  required Color divider,
  required Color chipBg,
  required Color chipText,
  required Color danger,
}) {
  final base = isNight ? NovelPalette.night : NovelPalette.sky;
  final primarySoft = Color.alphaBlend(
    primary.withValues(alpha: isNight ? 0.20 : 0.10),
    isNight ? surface : background,
  );
  final onAccent = primary.computeLuminance() > 0.28
      ? const Color(0xFF1A120C)
      : Colors.white;
  return base.copyWith(
    background: background,
    surface: surface,
    surfaceAlt: surface,
    primary: primary,
    primarySoft: primarySoft,
    secondary: secondary,
    textPrimary: textPrimary,
    textSecondary: textSecondary,
    divider: divider,
    navBackground: surface,
    progressTrack: divider,
    onAccent: onAccent,
    chipBg: chipBg,
    chipText: chipText,
    danger: danger,
    pageGradient: LinearGradient(colors: [background, background]),
    accentGradient: LinearGradient(colors: [primary, primary]),
  );
}

/// 日间主题预设：整体保持暖纸/浅色底 + 深色文字的阅读友好配色。
final List<NovelThemePreset> novelDayThemePresets = [
  NovelThemePreset(
    id: 'warm_paper',
    name: '暖纸橘光',
    description: '默认 · 暖纸底配橘色',
    palette: NovelPalette.sky,
  ),
  NovelThemePreset(
    id: 'pure_white',
    name: '纯白墨黑',
    description: '纯白底 · 墨绿主色',
    palette: _buildPalette(
      isNight: false,
      background: const Color(0xFFFFFFFF),
      surface: const Color(0xFFFFFFFF),
      primary: const Color(0xFF2F6D5D),
      secondary: const Color(0xFFB45309),
      textPrimary: const Color(0xFF17191A),
      textSecondary: const Color(0xFF6B7280),
      divider: const Color(0xFFE5E7EB),
      chipBg: const Color(0xFFF3F4F6),
      chipText: const Color(0xFF4B5563),
      danger: const Color(0xFFC4342B),
    ),
  ),
  NovelThemePreset(
    id: 'mist_blue',
    name: '晨雾蓝',
    description: '雾蓝底 · 海蓝主色',
    palette: _buildPalette(
      isNight: false,
      background: const Color(0xFFF2F6FB),
      surface: const Color(0xFFFFFFFF),
      primary: const Color(0xFF2F6FB0),
      secondary: const Color(0xFF2F6D5D),
      textPrimary: const Color(0xFF1B2430),
      textSecondary: const Color(0xFF64748B),
      divider: const Color(0xFFDDE6F0),
      chipBg: const Color(0xFFE9F0F8),
      chipText: const Color(0xFF475569),
      danger: const Color(0xFFC4342B),
    ),
  ),
  NovelThemePreset(
    id: 'sage',
    name: '浅豆绿',
    description: '豆绿底 · 草木绿主色',
    palette: _buildPalette(
      isNight: false,
      background: const Color(0xFFF2F6F1),
      surface: const Color(0xFFFFFFFF),
      primary: const Color(0xFF3F7D4E),
      secondary: const Color(0xFF8A6A2F),
      textPrimary: const Color(0xFF1D2A20),
      textSecondary: const Color(0xFF66756A),
      divider: const Color(0xFFDDE7DC),
      chipBg: const Color(0xFFE8F0E7),
      chipText: const Color(0xFF4B5C4F),
      danger: const Color(0xFFC4342B),
    ),
  ),
  NovelThemePreset(
    id: 'sakura',
    name: '浅樱粉',
    description: '淡粉底 · 莓果主色',
    palette: _buildPalette(
      isNight: false,
      background: const Color(0xFFFBF4F5),
      surface: const Color(0xFFFFFFFF),
      primary: const Color(0xFFC14F6C),
      secondary: const Color(0xFF5D6B9C),
      textPrimary: const Color(0xFF2B2024),
      textSecondary: const Color(0xFF7D6B72),
      divider: const Color(0xFFF0DDE1),
      chipBg: const Color(0xFFF7E8EC),
      chipText: const Color(0xFF5E4B52),
      danger: const Color(0xFFC4342B),
    ),
  ),
];

/// 夜间主题预设：炭黑/深色底 + 低亮度强调色，避免刺眼。
final List<NovelThemePreset> novelNightThemePresets = [
  NovelThemePreset(
    id: 'charcoal',
    name: '深夜炭火',
    description: '默认 · 炭黑底配铜橘',
    palette: NovelPalette.night,
  ),
  NovelThemePreset(
    id: 'pure_black',
    name: '纯黑夜',
    description: '纯黑底 · 更省电',
    palette: _buildPalette(
      isNight: true,
      background: const Color(0xFF000000),
      surface: const Color(0xFF121212),
      primary: const Color(0xFFE3A15C),
      secondary: const Color(0xFF57B594),
      textPrimary: const Color(0xFFEDEDED),
      textSecondary: const Color(0xFFA3A3A3),
      divider: const Color(0xFF262626),
      chipBg: const Color(0xFF1C1C1C),
      chipText: const Color(0xFFD4D4D4),
      danger: const Color(0xFFFF6B61),
    ),
  ),
  NovelThemePreset(
    id: 'midnight_blue',
    name: '子夜蓝',
    description: '深蓝底 · 柔蓝主色',
    palette: _buildPalette(
      isNight: true,
      background: const Color(0xFF0E141B),
      surface: const Color(0xFF161F2A),
      primary: const Color(0xFF6FA8DC),
      secondary: const Color(0xFF57B594),
      textPrimary: const Color(0xFFE8EEF5),
      textSecondary: const Color(0xFF9AA8B8),
      divider: const Color(0xFF243140),
      chipBg: const Color(0xFF1D2833),
      chipText: const Color(0xFFC7D3E0),
      danger: const Color(0xFFFF6B61),
    ),
  ),
  NovelThemePreset(
    id: 'forest',
    name: '暗夜森林',
    description: '墨绿底 · 森林绿主色',
    palette: _buildPalette(
      isNight: true,
      background: const Color(0xFF0E1511),
      surface: const Color(0xFF16211A),
      primary: const Color(0xFF63B883),
      secondary: const Color(0xFFD6A45C),
      textPrimary: const Color(0xFFE6EFE8),
      textSecondary: const Color(0xFF9BAFA1),
      divider: const Color(0xFF24352A),
      chipBg: const Color(0xFF1B2A20),
      chipText: const Color(0xFFC8D8CC),
      danger: const Color(0xFFFF6B61),
    ),
  ),
  NovelThemePreset(
    id: 'plum',
    name: '紫夜深灰',
    description: '深灰紫底 · 柔紫主色',
    palette: _buildPalette(
      isNight: true,
      background: const Color(0xFF14111A),
      surface: const Color(0xFF1D1926),
      primary: const Color(0xFFB08AD9),
      secondary: const Color(0xFF57B594),
      textPrimary: const Color(0xFFEFEAF7),
      textSecondary: const Color(0xFFABA2B8),
      divider: const Color(0xFF2E2839),
      chipBg: const Color(0xFF272132),
      chipText: const Color(0xFFD8D1E3),
      danger: const Color(0xFFFF6B61),
    ),
  ),
];

NovelThemePreset novelDayPresetFor(String id) {
  return novelDayThemePresets.firstWhere(
    (preset) => preset.id == id,
    orElse: () => novelDayThemePresets.first,
  );
}

NovelThemePreset novelNightPresetFor(String id) {
  return novelNightThemePresets.firstWhere(
    (preset) => preset.id == id,
    orElse: () => novelNightThemePresets.first,
  );
}

final novelThemeStoreProvider =
    NotifierProvider<NovelThemeStore, NovelThemeSettings>(NovelThemeStore.new);

class NovelThemeStore extends Notifier<NovelThemeSettings> {
  static const _dayKey = 'novel_theme_day_preset';
  static const _nightKey = 'novel_theme_night_preset';
  static const _dayBgKey = 'novel_theme_day_reader_bg';
  static const _dayTextKey = 'novel_theme_day_reader_text';
  static const _nightBgKey = 'novel_theme_night_reader_bg';
  static const _nightTextKey = 'novel_theme_night_reader_text';
  SharedPreferences? _prefs;

  @override
  NovelThemeSettings build() {
    return const NovelThemeSettings();
  }

  Color? _readColor(SharedPreferences prefs, String key) {
    final value = prefs.getInt(key);
    return value == null ? null : Color(value);
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    final dayId = prefs.getString(_dayKey);
    final nightId = prefs.getString(_nightKey);
    state = NovelThemeSettings(
      dayId: dayId != null && novelDayThemePresets.any((p) => p.id == dayId)
          ? dayId
          : 'warm_paper',
      nightId:
          nightId != null && novelNightThemePresets.any((p) => p.id == nightId)
          ? nightId
          : 'charcoal',
      dayReaderBackground: _readColor(prefs, _dayBgKey),
      dayReaderText: _readColor(prefs, _dayTextKey),
      nightReaderBackground: _readColor(prefs, _nightBgKey),
      nightReaderText: _readColor(prefs, _nightTextKey),
      initialized: true,
    );
  }

  Future<void> setDayPreset(String id) async {
    if (state.dayId == id &&
        state.dayReaderBackground == null &&
        state.dayReaderText == null) {
      return;
    }
    state = state.copyWith(dayId: id, clearDayReader: true);
    await _prefs?.setString(_dayKey, id);
    await _prefs?.remove(_dayBgKey);
    await _prefs?.remove(_dayTextKey);
  }

  Future<void> setNightPreset(String id) async {
    if (state.nightId == id &&
        state.nightReaderBackground == null &&
        state.nightReaderText == null) {
      return;
    }
    state = state.copyWith(nightId: id, clearNightReader: true);
    await _prefs?.setString(_nightKey, id);
    await _prefs?.remove(_nightBgKey);
    await _prefs?.remove(_nightTextKey);
  }

  Future<void> setReaderBackground({
    required bool night,
    required Color color,
  }) async {
    state = night
        ? state.copyWith(nightReaderBackground: color)
        : state.copyWith(dayReaderBackground: color);
    await _prefs?.setInt(night ? _nightBgKey : _dayBgKey, color.toARGB32());
  }

  Future<void> setReaderText({
    required bool night,
    required Color color,
  }) async {
    state = night
        ? state.copyWith(nightReaderText: color)
        : state.copyWith(dayReaderText: color);
    await _prefs?.setInt(night ? _nightTextKey : _dayTextKey, color.toARGB32());
  }

  Future<void> resetReaderColors({required bool night}) async {
    state = night
        ? state.copyWith(clearNightReader: true)
        : state.copyWith(clearDayReader: true);
    await _prefs?.remove(night ? _nightBgKey : _dayBgKey);
    await _prefs?.remove(night ? _nightTextKey : _dayTextKey);
  }
}
