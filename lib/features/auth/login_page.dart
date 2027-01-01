import 'dart:io';

import 'package:bot_toast/bot_toast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez_custom_tab/pixez_custom_tab.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pixez/app/leader.dart';
import 'package:pixez/core/i18n.dart';
import 'package:pixez/data/network/oauth_client.dart';
import 'package:pixez/features/auth/token_page.dart';
import 'package:pixez/features/auth/webview_page.dart';
import 'package:pixez/data/stores/user_setting.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/core/plugins/weiss_plugin.dart';
import 'package:url_launcher/url_launcher_string.dart';

class LoginPage extends ConsumerStatefulWidget {
  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: p.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: p.textPrimary),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Image.asset(
                    'assets/images/icon.png',
                    height: 86,
                    width: 86,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Pixiv 小说工坊',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: p.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _button(
                      context,
                      label: I18n.of(context).login,
                      filled: true,
                      onTap: () async {
                        try {
                          String url = await OAuthClient.generateWebviewUrl();
                          _launch(url);
                        } catch (e) {}
                      },
                    ),
                    const SizedBox(height: 10),
                    _button(
                      context,
                      label: I18n.of(context).dont_have_account,
                      filled: false,
                      onTap: () async {
                        try {
                          String url = await OAuthClient.generateWebviewUrl(
                            create: true,
                          );
                          _launch(url);
                        } catch (e) {}
                      },
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () async {
                        await showDialog(
                          context: context,
                          builder: (context) => TokenPage(),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          '使用 Token 登录',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: p.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () async {
                  const url = 'https://www.pixiv.net/terms/?page=term';
                  try {
                    await launchUrlString(url);
                  } catch (e) {}
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    I18n.of(context).terms,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: p.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _button(
    BuildContext context, {
    required String label,
    required bool filled,
    required VoidCallback onTap,
  }) {
    final p = context.novelPalette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: filled ? p.primary : p.surface,
          borderRadius: BorderRadius.circular(999),
          border: filled ? null : Border.all(color: p.divider),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: filled ? p.onAccent : p.textPrimary,
          ),
        ),
      ),
    );
  }

  _launch(url) async {
    if (Platform.isIOS) {
      final result = await Leader.push(context, WebViewPage(url: url));
      if (result == "OK") {
        Leader.pushUntilHome(context, initialIndex: 2);
      }
      return;
    }
    if (Platform.isMacOS) {
      try {
        CustomTabPlugin.launch(url);
      } catch (e) {
        BotToast.showText(text: e.toString());
      }
      return;
    }
    if (ref
        .read(userSettingProvider)
        .oauthNetworkMode
        .usesCompatibleConnection) {
      await WeissPlugin.start();
      await WeissPlugin.proxy();
      Leader.push(context, WebViewPage(url: url));
    } else {
      try {
        CustomTabPlugin.launch(url);
      } catch (e) {
        BotToast.showText(text: e.toString());
      }
    }
  }
}
