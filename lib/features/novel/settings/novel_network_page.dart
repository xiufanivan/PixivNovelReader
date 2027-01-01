import 'package:bot_toast/bot_toast.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/core/utils/haptic_util.dart';
import 'package:pixez/data/network/network_mode.dart';
import 'package:pixez/data/stores/user_setting.dart';

class NovelNetworkPage extends ConsumerStatefulWidget {
  const NovelNetworkPage({super.key});

  @override
  ConsumerState<NovelNetworkPage> createState() => _NovelNetworkPageState();
}

class _NovelNetworkPageState extends ConsumerState<NovelNetworkPage> {
  String _label(NetworkMode mode) {
    switch (mode) {
      case NetworkMode.ech:
        return 'ECH';
      case NetworkMode.http3:
        return 'HTTP/3';
      case NetworkMode.compat:
        return '兼容';
      case NetworkMode.standard:
        return '标准';
    }
  }

  IconData _icon(NetworkMode mode) {
    switch (mode) {
      case NetworkMode.ech:
        return Icons.lock_outline_rounded;
      case NetworkMode.http3:
        return Icons.bolt_rounded;
      case NetworkMode.compat:
        return Icons.swap_horiz_rounded;
      case NetworkMode.standard:
        return Icons.settings_ethernet_rounded;
    }
  }

  Future<void> _pickMode(NetworkMode current) async {
    final p = context.novelPalette;
    final result = await showDialog<NetworkMode>(
      context: context,
      barrierColor: Colors.black54,
      builder: (dialogCtx) {
        Widget option(NetworkMode mode) {
          final selected = current == mode;
          return Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Material(
              color: selected
                  ? p.primary.withValues(alpha: 0.10)
                  : p.background,
              borderRadius: BorderRadius.circular(14),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.of(dialogCtx).pop(mode),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected ? p.primary : p.divider,
                      width: selected ? 1.4 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected
                              ? p.primary.withValues(alpha: 0.16)
                              : p.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: p.divider),
                        ),
                        child: Icon(
                          _icon(mode),
                          size: 19,
                          color: selected ? p.primary : p.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          _label(mode),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                      if (selected)
                        Icon(Icons.check_rounded, size: 20, color: p.primary),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return Dialog(
          backgroundColor: p.surface,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 34),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '网络模式',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.of(dialogCtx).pop(),
                      child: SizedBox(
                        width: 30,
                        height: 30,
                        child: Icon(
                          Icons.close_rounded,
                          size: 19,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                for (final mode in NetworkMode.selectableValues) option(mode),
              ],
            ),
          ),
        );
      },
    );
    if (result == null || !mounted || result == current) return;
    HapticUtil.selectionClick();
    try {
      final notifier = ref.read(userSettingProvider.notifier);
      await notifier.setNetworkMode(result);
      await notifier.setOAuthNetworkMode(result);
      if (mounted) {
        BotToast.showText(text: '已切换为 ${_label(result)}');
      }
    } catch (e) {
      if (mounted) BotToast.showText(text: '切换失败：$e');
    }
  }

  Future<void> _editProxy(String? current) async {
    final p = context.novelPalette;
    final controller = TextEditingController(text: current ?? '');
    final result = await showDialog<String>(
      context: context,
      barrierColor: Colors.black54,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: p.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            '代理地址',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: p.textPrimary,
            ),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.url,
            style: TextStyle(fontSize: 14, color: p.textPrimary),
            decoration: InputDecoration(
              hintText: 'http://127.0.0.1:7890',
              hintStyle: TextStyle(fontSize: 13, color: p.textSecondary),
              isDense: true,
              filled: true,
              fillColor: p.background,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: p.divider),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: p.divider),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: p.primary, width: 1.4),
              ),
            ),
          ),
          actions: [
            if (current != null && current.isNotEmpty)
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(''),
                child: Text(
                  '清除',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: p.danger,
                  ),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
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
              onPressed: () =>
                  Navigator.of(dialogCtx).pop(controller.text.trim()),
              child: Text(
                '保存',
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
    controller.dispose();
    if (result == null || !mounted) return;
    HapticUtil.selectionClick();
    try {
      await ref.read(userSettingProvider.notifier).setProxyUrl(result);
      if (mounted) {
        BotToast.showText(text: result.isEmpty ? '已清除代理' : '代理已保存');
      }
    } catch (e) {
      if (mounted) BotToast.showText(text: '保存失败：$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    final setting = ref.watch(userSettingProvider);
    final proxy = setting.proxyUrl ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('网络与连接')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        children: [
          _sectionLabel(p, '连接'),
          Container(
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.divider),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _settingRow(
                  p,
                  icon: Icons.lan_outlined,
                  title: '网络模式',
                  value: _label(setting.networkMode),
                  onTap: () => _pickMode(setting.networkMode),
                ),
                Divider(height: 1, thickness: 1, color: p.divider),
                _settingRow(
                  p,
                  icon: Icons.route_outlined,
                  title: '代理地址',
                  value: proxy.isEmpty ? '未设置' : proxy,
                  onTap: () => _editProxy(setting.proxyUrl),
                ),
              ],
            ),
          ),
        ],
      ),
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

  Widget _settingRow(
    NovelPalette p, {
    required IconData icon,
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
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
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 19,
                color: p.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
