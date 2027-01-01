/*
 * Copyright (C) 2020. by perol_notsf, All rights reserved
 *
 * This program is free software: you can redistribute it and/or modify it under
 * the terms of the GNU General Public License as published by the Free Software
 * Foundation, either version 3 of the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful, but WITHOUT ANY
 * WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A
 * PARTICULAR PURPOSE.  See the GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License along with
 * this program. If not, see <http://www.gnu.org/licenses/>.
 */
import 'dart:async';

import 'package:pixez/core/services/lprinter.dart';
import 'package:flutter/services.dart';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pixez_deep_link/pixez_deep_link.dart';
import 'package:pixez/app/leader.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/core/constants.dart';
import 'package:pixez/core/services/fetcher.dart';
import 'package:pixez/core/i18n.dart';
import 'package:pixez/features/novel/discover/novel_discover_page.dart';
import 'package:pixez/features/novel/shelf/novel_new_page.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';
import 'package:pixez/features/novel/settings/novel_me_page.dart';
import 'package:pixez/data/stores/top_store.dart';
import 'package:pixez/data/stores/user_setting.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/core/utils/haptic_util.dart';

class NovelRail extends ConsumerStatefulWidget {
  final int initialIndex;

  const NovelRail({Key? key, this.initialIndex = 0}) : super(key: key);

  @override
  _NovelRailState createState() => _NovelRailState();
}

class _NovelRailState extends ConsumerState<NovelRail> {
  late int selectedIndex;
  DateTime? _preTime;
  StreamSubscription<Uri?>? _linkSub;
  late final List<Widget> _pageList;
  late final Set<int> _visited;

  @override
  void initState() {
    // 旧版 5 Tab 中的「设置」索引为 4，迁移到 3 Tab 后对应「我的」索引 2。
    final requested = widget.initialIndex;
    selectedIndex = requested >= 2 ? 2 : requested.clamp(0, 2);
    _pageList = [
      NovelNewPage(onOpenMe: () => _goTab(2), onOpenDiscover: () => _goTab(1)),
      NovelDiscoverPage(onOpenMe: () => _goTab(2)),
      NovelMePage(onOpenShelf: () => _goTab(0)),
    ];
    _visited = <int>{selectedIndex};
    Constants.type = 1;
    super.initState();
    Future.microtask(() {
      ref.read(fetcherProvider).context = context;
    });
    Future.microtask(_initDeepLinks);
  }

  void _goTab(int index) {
    if (!mounted || index == selectedIndex) return;
    HapticUtil.selectionClick();
    setState(() {
      selectedIndex = index;
      _visited.add(index);
    });
  }

  Future<void> _initDeepLinks() async {
    try {
      final latestLink = await DeepLinkPlugin.getLatestLink();
      if (latestLink != null && mounted) {
        final uri = Uri.tryParse(latestLink);
        if (uri != null) Leader.pushWithUri(context, uri);
      }
      _linkSub = DeepLinkPlugin.uriLinkStream.listen((Uri? link) {
        if (link != null && mounted) {
          Leader.pushWithUri(context, link);
        }
      });
    } catch (e) {
      LPrinter.d(e);
    }
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userSetting = ref.watch(userSettingProvider);
    final palette = context.novelPalette;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: palette.isNight
            ? Brightness.light
            : Brightness.dark,
        statusBarBrightness: palette.isNight
            ? Brightness.dark
            : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: palette.isNight
            ? Brightness.light
            : Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: PopScope(
        onPopInvokedWithResult: (didPop, result) async {
          ref
              .read(userSettingProvider.notifier)
              .setAnimContainer(!ref.read(userSettingProvider).animContainer);
          if (didPop) return;
          if (!ref.read(userSettingProvider).isReturnAgainToExit) {
            return;
          }
          if (_preTime == null ||
              DateTime.now().difference(_preTime!) > Duration(seconds: 2)) {
            setState(() {
              _preTime = DateTime.now();
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                duration: Duration(seconds: 1),
                content: Text(I18n.of(context).return_again_to_exit),
              ),
            );
          }
        },
        canPop:
            !userSetting.isReturnAgainToExit ||
            _preTime != null &&
                DateTime.now().difference(_preTime!) <= Duration(seconds: 2),
        child: NovelOnstageMediaQuery(
          builder: (context) => Scaffold(
            backgroundColor: palette.background,
            bottomNavigationBar: _buildNavigationBar(context),
            body: Stack(
              children: [
                for (var i = 0; i < _pageList.length; i++)
                  if (_visited.contains(i))
                    Positioned.fill(
                      child: _NovelFadeTab(
                        key: ValueKey<int>(i),
                        visible: selectedIndex == i,
                        child: _pageList[i],
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationBar(BuildContext context) {
    final palette = context.novelPalette;
    final items = <(String, IconData, IconData)>[
      ('书架', Icons.menu_book_outlined, Icons.menu_book_rounded),
      ('发现', Icons.explore_outlined, Icons.explore_rounded),
      ('我的', Icons.person_outline_rounded, Icons.person_rounded),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.navBackground,
        border: Border(top: BorderSide(color: palette.divider, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (selectedIndex == i) {
                        ref.read(topStoreProvider).setTop("${i + 1}00");
                        return;
                      }
                      _goTab(i);
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 46,
                          height: 27,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: selectedIndex == i
                                ? palette.primarySoft
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 150),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, animation) {
                              final scale = Tween<double>(
                                begin: 0.86,
                                end: 1.0,
                              ).animate(animation);
                              return FadeTransition(
                                opacity: animation,
                                child: ScaleTransition(
                                  scale: scale,
                                  child: child,
                                ),
                              );
                            },
                            child: Icon(
                              selectedIndex == i ? items[i].$3 : items[i].$2,
                              key: ValueKey<bool>(selectedIndex == i),
                              size: 20,
                              color: selectedIndex == i
                                  ? palette.primary
                                  : palette.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          items[i].$1,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: selectedIndex == i
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: selectedIndex == i
                                ? palette.primary
                                : palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 主 Tab 页的淡入淡出容器：保留各页状态与滚动位置，不做横向滑动。
class _NovelFadeTab extends StatelessWidget {
  const _NovelFadeTab({super.key, required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: ExcludeSemantics(
        excluding: !visible,
        child: ExcludeFocus(
          excluding: !visible,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: visible ? 1.0 : 0.0),
            duration: visible
                ? const Duration(milliseconds: 180)
                : const Duration(milliseconds: 120),
            curve: visible ? Curves.easeOutCubic : Curves.easeInCubic,
            builder: (context, opacity, child) {
              return Opacity(
                opacity: opacity,
                child: Offstage(
                  offstage: opacity <= 0.001,
                  child: TickerMode(
                    enabled: visible,
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
              );
            },
            child: child,
          ),
        ),
      ),
    );
  }
}
