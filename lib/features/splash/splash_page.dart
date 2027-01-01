import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pixez/app/leader.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/app/theme/novel_theme_store.dart';
import 'package:pixez/data/stores/user_setting.dart';
import 'package:pixez/features/splash/splash_store.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    // 触发兼容网络模式的 DNS 预取，不阻塞启动页展示。
    ref.read(splashStoreProvider.notifier).hello();
  }

  void _goHome() {
    if (!mounted || _navigated) return;
    _navigated = true;
    Leader.pushUntilHome(context);
  }

  @override
  Widget build(BuildContext context) {
    final setting = ref.watch(userSettingProvider);
    final themeSettings = ref.watch(novelThemeStoreProvider);
    final palette = context.novelPalette;
    final ready = setting.themeInitState == 1 && themeSettings.initialized;
    if (ready) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goHome());
    }
    final overlay =
        (palette.isNight
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark)
            .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: palette.background,
              systemNavigationBarIconBrightness: palette.isNight
                  ? Brightness.light
                  : Brightness.dark,
              systemNavigationBarContrastEnforced: false,
            );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: Scaffold(
        backgroundColor: palette.background,
        body: Center(
          child: Semantics(
            label: 'Pixiv 小说工坊',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Image.asset(
                    'assets/images/icon.png',
                    width: 104,
                    height: 104,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Pixiv 小说工坊',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: palette.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
