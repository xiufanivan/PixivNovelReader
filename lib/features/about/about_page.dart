import 'package:bot_toast/bot_toast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/features/about/about_links.dart';
import 'package:pixez/features/about/about_privacy_page.dart';
import 'package:url_launcher/url_launcher_string.dart';

class AboutPage extends StatelessWidget {
  final bool? newVersion;

  const AboutPage({Key? key, this.newVersion}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    return Scaffold(
      appBar: AppBar(title: const Text('关于')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          _buildIdentity(context),
          const SizedBox(height: 28),
          _sectionLabel(p, '应用'),
          _card(p, [
            _row(
              context,
              icon: Icons.system_update_outlined,
              title: '检查更新',
              trailing: _chevron(p),
              onTap: () => _checkUpdate(context),
            ),
            _divider(p),
            _row(
              context,
              icon: Icons.description_outlined,
              title: '开源许可',
              trailing: _chevron(p),
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'Pixiv 小说工坊',
              ),
            ),
          ]),
          _sectionLabel(p, '项目'),
          _card(p, [
            _row(
              context,
              icon: Icons.code_rounded,
              title: '上游项目',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Pixez Flutter',
                    style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.open_in_new_rounded,
                    size: 16,
                    color: p.textSecondary,
                  ),
                ],
              ),
              onTap: () =>
                  launchUrlString('https://github.com/Notsfsssf/pixez-flutter'),
            ),
          ]),
          _sectionLabel(p, '支持'),
          _card(p, [
            _row(
              context,
              icon: Icons.chat_bubble_outline_rounded,
              title: '问题反馈',
              trailing: _chevron(p),
              onTap: () => _openFeedback(context),
            ),
            _divider(p),
            _row(
              context,
              icon: Icons.privacy_tip_outlined,
              title: '隐私说明',
              trailing: _chevron(p),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AboutPrivacyPage()),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildIdentity(BuildContext context) {
    final p = context.novelPalette;
    return Column(
      children: [
        Container(
          width: 96,
          height: 96,
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: p.primarySoft,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: p.divider),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.asset('assets/images/icon.png', width: 78, height: 78),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Pixiv 小说工坊',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: p.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        FutureBuilder<PackageInfo>(
          future: PackageInfo.fromPlatform(),
          builder: (context, snapshot) {
            final info = snapshot.data;
            if (info == null) return const SizedBox(height: 26);
            final build = info.buildNumber.isEmpty
                ? ''
                : ' · ${info.buildNumber}';
            return Container(
              height: 26,
              padding: const EdgeInsets.symmetric(horizontal: 11),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.divider),
              ),
              child: Text(
                'v${info.version}$build',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: p.textSecondary,
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _sectionLabel(NovelPalette p, String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 16, 2, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: p.textSecondary,
        ),
      ),
    );
  }

  Widget _card(NovelPalette p, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }

  Widget _divider(NovelPalette p) =>
      Divider(height: 1, thickness: 1, color: p.divider);

  Widget _chevron(NovelPalette p) =>
      Icon(Icons.chevron_right_rounded, size: 20, color: p.textSecondary);

  Widget _row(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Widget trailing,
    VoidCallback? onTap,
  }) {
    final p = context.novelPalette;
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.chipBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: p.textPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
          ),
          trailing,
        ],
      ),
    );
    if (onTap == null) return row;
    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onTap, child: row),
    );
  }

  Future<void> _checkUpdate(BuildContext context) async {
    if (!AboutLinks.hasUpdateSource) {
      BotToast.showText(text: '检查更新功能待项目地址配置后开放');
      return;
    }
    try {
      final info = await PackageInfo.fromPlatform();
      final latest = await AppUpdateService.fetchLatest();
      if (!context.mounted) return;
      if (latest == null ||
          !AppUpdateService.isNewerVersion(latest.tagName, info.version)) {
        BotToast.showText(text: '当前已是最新版本');
        return;
      }
      final open = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) {
          final p = dialogCtx.novelPalette;
          return AlertDialog(
            backgroundColor: p.surface,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              '发现新版本 ${latest.tagName}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: p.textPrimary,
              ),
            ),
            content: latest.body.trim().isEmpty
                ? null
                : ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 260),
                    child: SingleChildScrollView(
                      child: Text(
                        latest.body.trim(),
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.6,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(false),
                child: Text(
                  '取消',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(true),
                child: Text(
                  '前往下载',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: p.primary,
                  ),
                ),
              ),
            ],
          );
        },
      );
      if (open == true && latest.htmlUrl.isNotEmpty) {
        await launchUrlString(latest.htmlUrl);
      }
    } catch (_) {
      if (context.mounted) {
        BotToast.showText(text: '检查更新失败，请稍后重试');
      }
    }
  }

  Future<void> _openFeedback(BuildContext context) async {
    if (!AboutLinks.hasFeedback) {
      BotToast.showText(text: '问题反馈功能待项目地址配置后开放');
      return;
    }
    await launchUrlString(AboutLinks.feedbackUrl);
  }
}
