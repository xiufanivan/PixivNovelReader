import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// 应用界面配色令牌：日间「暖纸橘光」/ 夜间「深夜炭火」。
/// 扁平化设计：纯色块 + 1px 描边，不使用渐变、毛玻璃与投影。
@immutable
class NovelPalette extends ThemeExtension<NovelPalette> {
  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color primary;
  final Color primarySoft;
  final Color secondary;
  final Color textPrimary;
  final Color textSecondary;
  final Color divider;
  final Color navBackground;
  final Color shadow;
  final Color tabBackground;
  final Color progressTrack;
  final Color onAccent;
  final Color chipBg;
  final Color chipText;
  final Color danger;
  final LinearGradient pageGradient;
  final LinearGradient accentGradient;
  final double cardRadius;
  final double controlRadius;
  final bool isNight;

  const NovelPalette({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.primary,
    required this.primarySoft,
    required this.secondary,
    required this.textPrimary,
    required this.textSecondary,
    required this.divider,
    required this.navBackground,
    required this.shadow,
    required this.tabBackground,
    required this.progressTrack,
    required this.onAccent,
    required this.chipBg,
    required this.chipText,
    required this.danger,
    required this.pageGradient,
    required this.accentGradient,
    required this.cardRadius,
    required this.controlRadius,
    required this.isNight,
  });

  /// 日间主题「暖纸橘光」：暖纸底、纯白卡片、墨灰文字、橘色主按钮、深绿辅助。
  static const sky = NovelPalette(
    background: Color(0xFFF7F6F2),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFFFFFFF),
    primary: Color(0xFFD2460A),
    primarySoft: Color(0xFFFFF0E6),
    secondary: Color(0xFF2F6D5D),
    textPrimary: Color(0xFF1F2321),
    textSecondary: Color(0xFF68706B),
    divider: Color(0xFFE7E4DD),
    navBackground: Color(0xFFFFFFFF),
    shadow: Color(0x00000000),
    tabBackground: Color(0xFFF0EEE8),
    progressTrack: Color(0xFFE7E4DD),
    onAccent: Color(0xFFFFFFFF),
    chipBg: Color(0xFFF0EEE8),
    chipText: Color(0xFF4B524E),
    danger: Color(0xFFC4342B),
    pageGradient: LinearGradient(
      colors: [Color(0xFFF7F6F2), Color(0xFFF7F6F2)],
    ),
    accentGradient: LinearGradient(
      colors: [Color(0xFFD2460A), Color(0xFFD2460A)],
    ),
    cardRadius: 18,
    controlRadius: 99,
    isNight: false,
  );

  /// 夜间主题「深夜炭火」：炭黑底、深灰卡片、铜橘强调、柔绿辅助。
  static const night = NovelPalette(
    background: Color(0xFF121211),
    surface: Color(0xFF1B1B19),
    surfaceAlt: Color(0xFF1B1B19),
    primary: Color(0xFFD6824C),
    primarySoft: Color(0xFF2B1B11),
    secondary: Color(0xFF57B594),
    textPrimary: Color(0xFFF3F1EC),
    textSecondary: Color(0xFFA6A39B),
    divider: Color(0xFF2C2B27),
    navBackground: Color(0xFF121211),
    shadow: Color(0x00000000),
    tabBackground: Color(0xFF1B1B19),
    progressTrack: Color(0xFF2C2B27),
    onAccent: Color(0xFF1A0F08),
    chipBg: Color(0xFF24231F),
    chipText: Color(0xFFD8D4CB),
    danger: Color(0xFFFF6B61),
    pageGradient: LinearGradient(
      colors: [Color(0xFF121211), Color(0xFF121211)],
    ),
    accentGradient: LinearGradient(
      colors: [Color(0xFFD6824C), Color(0xFFD6824C)],
    ),
    cardRadius: 18,
    controlRadius: 99,
    isNight: true,
  );

  static NovelPalette of(BuildContext context) {
    final theme = Theme.of(context);
    final ext = theme.extension<NovelPalette>();
    if (ext != null) return ext;
    return theme.brightness == Brightness.dark ? night : sky;
  }

  @override
  NovelPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? primary,
    Color? primarySoft,
    Color? secondary,
    Color? textPrimary,
    Color? textSecondary,
    Color? divider,
    Color? navBackground,
    Color? shadow,
    Color? tabBackground,
    Color? progressTrack,
    Color? onAccent,
    Color? chipBg,
    Color? chipText,
    Color? danger,
    LinearGradient? pageGradient,
    LinearGradient? accentGradient,
    double? cardRadius,
    double? controlRadius,
    bool? isNight,
  }) {
    return NovelPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      primary: primary ?? this.primary,
      primarySoft: primarySoft ?? this.primarySoft,
      secondary: secondary ?? this.secondary,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      divider: divider ?? this.divider,
      navBackground: navBackground ?? this.navBackground,
      shadow: shadow ?? this.shadow,
      tabBackground: tabBackground ?? this.tabBackground,
      progressTrack: progressTrack ?? this.progressTrack,
      onAccent: onAccent ?? this.onAccent,
      chipBg: chipBg ?? this.chipBg,
      chipText: chipText ?? this.chipText,
      danger: danger ?? this.danger,
      pageGradient: pageGradient ?? this.pageGradient,
      accentGradient: accentGradient ?? this.accentGradient,
      cardRadius: cardRadius ?? this.cardRadius,
      controlRadius: controlRadius ?? this.controlRadius,
      isNight: isNight ?? this.isNight,
    );
  }

  @override
  NovelPalette lerp(ThemeExtension<NovelPalette>? other, double t) {
    if (other is! NovelPalette) return this;
    return NovelPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      navBackground: Color.lerp(navBackground, other.navBackground, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      tabBackground: Color.lerp(tabBackground, other.tabBackground, t)!,
      progressTrack: Color.lerp(progressTrack, other.progressTrack, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      chipBg: Color.lerp(chipBg, other.chipBg, t)!,
      chipText: Color.lerp(chipText, other.chipText, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      pageGradient: LinearGradient.lerp(pageGradient, other.pageGradient, t)!,
      accentGradient: LinearGradient.lerp(
        accentGradient,
        other.accentGradient,
        t,
      )!,
      cardRadius: lerpDouble(cardRadius, other.cardRadius, t)!,
      controlRadius: lerpDouble(controlRadius, other.controlRadius, t)!,
      isNight: t < 0.5 ? isNight : other.isNight,
    );
  }

  static double? lerpDouble(num a, num b, double t) {
    return a + (b - a) * t;
  }
}

extension NovelPaletteContext on BuildContext {
  NovelPalette get novelPalette => NovelPalette.of(this);
}

class NovelTheme {
  static ThemeData get light => _build(NovelPalette.sky);
  static ThemeData get dark => _build(NovelPalette.night);

  static ThemeData fromPalette(NovelPalette palette) => _build(palette);

  static ThemeData _build(NovelPalette p) {
    final brightness = p.isNight ? Brightness.dark : Brightness.light;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: p.primary,
          brightness: brightness,
        ).copyWith(
          primary: p.primary,
          onPrimary: p.onAccent,
          primaryContainer: p.primarySoft,
          onPrimaryContainer: p.isNight ? p.primary : p.textPrimary,
          secondary: p.secondary,
          onSecondary: p.isNight ? const Color(0xFF0F1B17) : Colors.white,
          secondaryContainer: p.primarySoft,
          onSecondaryContainer: p.textPrimary,
          surface: p.background,
          onSurface: p.textPrimary,
          surfaceContainerLowest: p.background,
          surfaceContainerLow: p.surface,
          surfaceContainer: p.surface,
          surfaceContainerHigh: p.surfaceAlt,
          surfaceContainerHighest: p.surfaceAlt,
          onSurfaceVariant: p.textSecondary,
          outline: p.divider,
          outlineVariant: p.divider,
          shadow: p.shadow,
          surfaceTint: Colors.transparent,
          error: p.danger,
          onError: Colors.white,
        );

    final overlay = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: p.isNight ? Brightness.light : Brightness.dark,
      statusBarBrightness: p.isNight ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: p.isNight
          ? Brightness.light
          : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );

    return ThemeData(
      brightness: brightness,
      useMaterial3: true,
      extensions: [p],
      colorScheme: scheme,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      cardColor: p.surface,
      dividerColor: p.divider,
      primaryColor: p.primary,
      splashFactory: InkRipple.splashFactory,
      highlightColor: p.primary.withValues(alpha: 0.05),
      splashColor: p.primary.withValues(alpha: 0.08),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: NovelPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      iconTheme: IconThemeData(color: p.textPrimary),
      cardTheme: CardThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: Colors.transparent,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: p.divider),
        ),
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: p.background,
        foregroundColor: p.textPrimary,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: p.textPrimary,
        ),
        iconTheme: IconThemeData(color: p.textPrimary),
        systemOverlayStyle: overlay,
      ),
      tabBarTheme: TabBarThemeData(
        indicatorColor: p.primary,
        indicatorSize: TabBarIndicatorSize.label,
        labelColor: p.primary,
        unselectedLabelColor: p.textSecondary,
        dividerColor: Colors.transparent,
        labelStyle: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        elevation: 0,
        backgroundColor: p.navBackground,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? p.primary : p.textSecondary,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 10.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? p.primary : p.textSecondary,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.chipBg,
        selectedColor: p.primary,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          fontSize: 12,
          color: p.chipText,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: TextStyle(
          fontSize: 12,
          color: p.onAccent,
          fontWeight: FontWeight.w700,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        modalBackgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: p.surface,
        hintStyle: TextStyle(color: p.textSecondary, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: p.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: p.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: p.primary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: p.onAccent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(p.controlRadius),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: p.primary,
        inactiveTrackColor: p.progressTrack,
        thumbColor: p.primary,
        overlayColor: p.primary.withValues(alpha: 0.14),
        trackHeight: 4,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.onAccent;
          return p.isNight ? p.textSecondary : p.surface;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.primary;
          return p.progressTrack;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.primary;
          return p.divider;
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.isNight ? p.surfaceAlt : p.textPrimary,
        contentTextStyle: TextStyle(
          color: p.isNight ? p.textPrimary : Colors.white,
          fontSize: 13.5,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(p.controlRadius),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.primary,
        linearTrackColor: p.progressTrack,
        circularTrackColor: p.progressTrack,
      ),
    );
  }
}

/// 扁平页面背景：纯色底，不再绘制渐变光晕。
class NovelBackdrop extends StatelessWidget {
  final Widget child;

  const NovelBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    return ColoredBox(color: p.background, child: child);
  }
}

/// 扁平化页面转场：新页面淡入并从右侧轻微位移，下层页面同步轻微后退。
/// 时长控制在 240ms，避免默认缩放转场的突兀感。
class NovelPageTransitionsBuilder extends PageTransitionsBuilder {
  const NovelPageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 240);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 200);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final enter = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final leave = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final incoming = FadeTransition(
      opacity: Tween<double>(begin: 0.0, end: 1.0).animate(enter),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.055, 0.0),
          end: Offset.zero,
        ).animate(enter),
        child: child,
      ),
    );
    return FadeTransition(
      opacity: Tween<double>(begin: 1.0, end: 0.88).animate(leave),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset.zero,
          end: const Offset(-0.018, 0.0),
        ).animate(leave),
        child: incoming,
      ),
    );
  }
}
