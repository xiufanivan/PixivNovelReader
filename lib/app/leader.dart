/*
 * Copyright (C) 2020. by perol_notsf, All rights reserved
 *
 * This program is free software: you can redistribute it and/or modify it under
 * the terms of the GNU General Public License as published by the Free Software
 * Foundation, either version 3 of the License, or (at your option) any later version.
 */

import 'package:bot_toast/bot_toast.dart';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/app/app_container.dart';
import 'package:pixez/core/services/lprinter.dart';
import 'package:pixez/data/models/account.dart';
import 'package:pixez/data/network/oauth_client.dart';
import 'package:pixez/features/novel/novel_rail.dart';
import 'package:pixez/features/novel/series/novel_series_page.dart';
import 'package:pixez/features/novel/reader/novel_viewer.dart';
import 'package:pixez/data/stores/account_store.dart';

class Leader {
  static Future<void> pushUntilHome(
    BuildContext context, {
    int initialIndex = 0,
  }) async {
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (context, animation, secondaryAnimation) =>
            NovelRail(initialIndex: initialIndex),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.98, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
      (route) => false,
    );
  }

  static void popUtilHome(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  /// 只保留小说 App 需要的深链：OAuth 登录回调、小说系列和单篇。
  static Future<bool> pushWithUri(BuildContext context, Uri link) async {
    if (link.path.contains('novel') && link.path.contains('series')) {
      final id = int.tryParse(link.pathSegments.last);
      if (id != null) {
        Leader.push(context, NovelSeriesPage(id));
        return true;
      }
    }
    if (link.scheme == 'pixiv' && link.host.contains('account')) {
      try {
        BotToast.showText(text: 'working....');
        final code = link.queryParameters['code'];
        if (code == null) return false;
        final Response response = await oAuthClient.code2Token(code);
        final AccountResponse accountResponse = Account.fromJson(response.data)
            .response;
        final user = accountResponse.user;
        final accountPersist = AccountPersist(
          userId: user.id,
          userImage: user.profileImageUrls.px170x170,
          accessToken: accountResponse.accessToken,
          refreshToken: accountResponse.refreshToken,
          deviceToken: '',
          passWord: 'no more',
          name: user.name,
          account: user.account,
          mailAddress: user.mailAddress,
          isPremium: user.isPremium ? 1 : 0,
          xRestrict: user.xRestrict,
          isMailAuthorized: user.isMailAuthorized ? 1 : 0,
        );
        await appContainer
            .read(accountStoreProvider.notifier)
            .saveSingle(accountPersist);
        BotToast.showText(text: 'Login Success');
        pushUntilHome(context, initialIndex: 2);
        return true;
      } catch (e) {
        LPrinter.d(e);
        BotToast.showText(text: e.toString());
        return false;
      }
    }
    final idParam = link.queryParameters['id'];
    if ((link.host.contains('novel') || link.path.contains('novel')) &&
        idParam != null) {
      final id = int.tryParse(idParam);
      if (id != null) {
        Leader.push(context, NovelViewerPage(id: id));
        return true;
      }
    }
    if (link.host.contains('novel')) {
      final id = int.tryParse(link.pathSegments.last);
      if (id != null) {
        Leader.push(context, NovelViewerPage(id: id));
        return true;
      }
    }
    return false;
  }

  static Future<dynamic> pushWithScaffold(
    BuildContext context,
    Widget widget, {
    Widget? icon,
    Widget? title,
  }) {
    return Navigator.of(context)
        .push(MaterialPageRoute(builder: (context) => Scaffold(body: widget)));
  }

  /// 通过统一页面转场打开页面。
  ///
  /// 当前所有目标页面都自带 `Scaffold`；不能再额外包一层 `Scaffold`，
  /// 否则外层会移除键盘 `viewInsets` 并触发多余的整页重建。
  static Future<dynamic> push(
    BuildContext context,
    Widget widget, {
    Widget? icon,
    Widget? title,
    bool forceSkipWrap = false,
  }) {
    return Navigator.of(context)
        .push(MaterialPageRoute(builder: (context) => widget));
  }
}
