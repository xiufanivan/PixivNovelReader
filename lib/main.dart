/*
 * Copyright (C) 2020. by perol_notsf, All rights reserved
 *
 * This program is free software: you can redistribute it and/or modify it under
 * the terms of the GNU General Public License as published by the Free Software
 * Foundation, either version 3 of the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful, but WITHOUT ANY
 * WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
 * FOR A PARTICULAR PURPOSE.  See the GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License along with
 * this program. If not, see <http://www.gnu.org/licenses/>.
 *
 */
import 'dart:async';
import 'dart:io';

import 'package:bot_toast/bot_toast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pixez/app/app_container.dart';
import 'package:pixez/app/route_observer.dart';
import 'package:pixez/core/services/illust_cacher.dart';
import 'package:pixez/core/i18n.dart';
import 'package:pixez/features/splash/splash_page.dart';
import 'package:pixez/data/stores/account_store.dart';
import 'package:pixez/data/stores/mute_store.dart';
import 'package:pixez/data/stores/top_store.dart';
import 'package:pixez/data/stores/user_setting.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/app/theme/novel_theme_store.dart';
import 'package:pixez/src/generated/i18n/app_localizations.dart';
import 'package:rhttp/rhttp.dart';

main(List<String> args) async {
  await Rhttp.init();
  await MmapCache.init();
  WidgetsFlutterBinding.ensureInitialized();
  PaintingBinding.instance.imageCache.maximumSize = 600;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 80 << 20;

  runApp(
    UncontrolledProviderScope(
      container: appContainer,
      child: MyApp(arguments: args),
    ),
  );
}

class MyApp extends ConsumerStatefulWidget {
  final List<String> arguments;

  const MyApp({super.key, required this.arguments});
  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> with WidgetsBindingObserver {
  AppLifecycleState? _appState;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (Platform.isIOS) {
      setState(() {
        _appState = state;
      });
    }
  }

  @override
  void dispose() {
    fetcherSubscription.cancel();
    if (Platform.isIOS) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  late StreamSubscription<String> fetcherSubscription;

  void _applySystemChrome() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
        statusBarColor: Colors.transparent,
      ),
    );
  }

  @override
  void initState() {
    _applySystemChrome();
    fetcherSubscription = ref.read(topStoreProvider).topStream.listen((event) {
      if (event == "main") {
        setState(() {});
      }
    });
    Future.microtask(() {
      ref.read(novelThemeStoreProvider.notifier).init();
      ref.read(userSettingProvider.notifier).askInit();
      ref.read(userSettingProvider.notifier).init();
      ref.read(accountStoreProvider.notifier).fetch();
      ref.read(muteStoreProvider.notifier).init();
    });

    super.initState();
    if (Platform.isIOS) WidgetsBinding.instance.addObserver(this);
  }

  @override
  Widget build(BuildContext context) {
    final userSetting = ref.watch(userSettingProvider);
    final themeSettings = ref.watch(novelThemeStoreProvider);
    return _buildMaterial(context, userSetting, themeSettings);
  }

  Widget _buildMaterial(
    BuildContext context,
    UserSettingState userSetting,
    NovelThemeSettings themeSettings,
  ) {
    final dayPalette = novelDayPresetFor(themeSettings.dayId).palette;
    final nightPalette = novelNightPresetFor(themeSettings.nightId).palette;
    final botToastBuilder = BotToastInit();
    return MaterialApp(
      navigatorObservers: [BotToastNavigatorObserver(), routeObserver],
      locale: userSetting.locale,
      home: const SplashPage(),
      title: 'Pixiv 小说工坊',
      builder: (context, child) {
        if (Platform.isIOS) child = _buildMaskBuilder(context, child);
        child = botToastBuilder(context, child);
        I18n.context = context;
        return child;
      },
      themeMode: userSetting.themeMode,
      theme: NovelTheme.fromPalette(dayPalette),
      darkTheme: NovelTheme.fromPalette(nightPalette),
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }

  Widget? _buildMaskBuilder(BuildContext context, Widget? widget) {
    if (!ref.read(userSettingProvider).nsfwMask) return widget;
    final needShowMask = _appState == AppLifecycleState.inactive;
    return Stack(
      children: [
        widget ?? const SizedBox.shrink(),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          child: needShowMask
              ? Container(
                  key: const ValueKey('recent_screen_mask'),
                  color: Theme.of(context).canvasColor,
                  child: const Center(child: Icon(Icons.privacy_tip_outlined)),
                )
              : const SizedBox.shrink(key: ValueKey('recent_screen_unmask')),
        ),
      ],
    );
  }
}
