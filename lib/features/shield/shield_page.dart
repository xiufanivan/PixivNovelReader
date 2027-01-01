import 'package:bot_toast/bot_toast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pixez/core/i18n.dart';
import 'package:pixez/data/models/ban_illust_id.dart';
import 'package:pixez/data/models/ban_tag.dart';
import 'package:pixez/data/models/ban_user_id.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';
import 'package:pixez/data/stores/mute_store.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez/core/utils/haptic_util.dart';
class ShieldPage extends ConsumerStatefulWidget {
  @override
  _ShieldPageState createState() => _ShieldPageState();
}

class _ShieldPageState extends ConsumerState<ShieldPage> {
  @override
  void initState() {
    final muteStore = ref.read(muteStoreProvider.notifier);
    muteStore.fetchBanIllusts();
    muteStore.fetchBanUserIds();
    muteStore.fetchBanTags();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final muteStore = ref.watch(muteStoreProvider);
    final sortedBanTags = muteStore.banTags.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return Scaffold(
      appBar: AppBar(title: const Text('内容与屏蔽')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        children: [
          _sectionLabel(context, '标签屏蔽', onAdd: () => _showBanTagAddDialog(context)),
          _sectionCard(
            context,
            emptyText: '暂无屏蔽标签',
            children: sortedBanTags
                .map(
                  (f) => _chip(
                    context,
                    label: f.name,
                    onTap: () => deleteTag(context, f),
                    onLongPress: () {
                      HapticUtil.heavy();
                      Clipboard.setData(ClipboardData(text: f.name));
                      BotToast.showText(
                        text: I18n.of(context).copied_to_clipboard,
                      );
                    },
                  ),
                )
                .toList(),
          ),
          _sectionLabel(context, '作者屏蔽'),
          _sectionCard(
            context,
            emptyText: '暂无屏蔽作者',
            children: muteStore.banUserIds
                .map(
                  (f) => _chip(
                    context,
                    label: f.name ?? '',
                    onTap: () => _deleteUserIdTag(context, f),
                  ),
                )
                .toList(),
          ),
          _sectionLabel(context, '作品 ID 屏蔽'),
          _sectionCard(
            context,
            emptyText: '暂无屏蔽作品',
            children: muteStore.banillusts
                .map(
                  (f) => _chip(
                    context,
                    label: f.name,
                    onTap: () => _deleteIllust(context, f),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String title, {VoidCallback? onAdd}) {
    final p = context.novelPalette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 16, 2, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: p.textSecondary,
              ),
            ),
          ),
          if (onAdd != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onAdd,
              child: Container(
                height: 28,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.primarySoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, size: 14, color: p.primary),
                    const SizedBox(width: 3),
                    Text(
                      '添加',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: p.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sectionCard(
    BuildContext context, {
    required String emptyText,
    required List<Widget> children,
  }) {
    final p = context.novelPalette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.divider),
      ),
      child: children.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(
                emptyText,
                style: TextStyle(fontSize: 12.5, color: p.textSecondary),
              ),
            )
          : Wrap(spacing: 8, runSpacing: 8, children: children),
    );
  }

  Widget _chip(
    BuildContext context, {
    required String label,
    required VoidCallback onTap,
    VoidCallback? onLongPress,
  }) {
    final p = context.novelPalette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: p.chipBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: p.divider),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 170),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.chipText,
                ),
              ),
            ),
            const SizedBox(width: 5),
            Icon(Icons.close_rounded, size: 13, color: p.textSecondary),
          ],
        ),
      ),
    );
  }

  Future deleteTag(BuildContext context, BanTagPersist f) async {
    final ok = await showNovelConfirmDialog(
      context,
      title: I18n.of(context).delete,
      message: I18n.of(context).delete_tag,
      confirmText: '移除',
      danger: true,
    );
    if (ok) {
      ref.read(muteStoreProvider.notifier).deleteBanTag(f.id!);
    }
  }

  _showBanTagAddDialog(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      barrierColor: Colors.black54,
      builder: (dialogCtx) {
        final dp = dialogCtx.novelPalette;
        return Dialog(
          backgroundColor: dp.surface,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 34),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: dp.divider),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  I18n.of(dialogCtx).input,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: dp.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  autofocus: true,
                  style: TextStyle(fontSize: 13.5, color: dp.textPrimary),
                  decoration: InputDecoration(
                    hintText: I18n.of(dialogCtx).input_regexp_hint,
                    hintStyle: TextStyle(fontSize: 12, color: dp.textSecondary),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    filled: true,
                    fillColor: dp.chipBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: dp.divider),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: dp.divider),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: dp.primary),
                    ),
                  ),
                  onSubmitted: (value) {
                    Navigator.pop(dialogCtx, value);
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.pop(dialogCtx),
                        child: Container(
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: dp.chipBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            I18n.of(dialogCtx).cancel,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: dp.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.pop(dialogCtx, controller.text),
                        child: Container(
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: dp.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            I18n.of(dialogCtx).ok,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: dp.onAccent,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    final text = result?.trim() ?? '';
    controller.dispose();
    if (text.isNotEmpty) {
      ref
          .read(muteStoreProvider.notifier)
          .insertBanTag(BanTagPersist(name: text, translateName: ""));
    }
  }

  Future _deleteIllust(BuildContext context, BanIllustIdPersist f) async {
    final ok = await showNovelConfirmDialog(
      context,
      title: I18n.of(context).delete,
      message: I18n.of(context).delete_tag,
      confirmText: '移除',
      danger: true,
    );
    if (ok) {
      ref.read(muteStoreProvider.notifier).deleteBanIllusts(f.id!);
    }
  }

  Future _deleteUserIdTag(BuildContext context, BanUserIdPersist f) async {
    final ok = await showNovelConfirmDialog(
      context,
      title: I18n.of(context).delete,
      message: I18n.of(context).delete_tag,
      confirmText: '移除',
      danger: true,
    );
    if (ok) {
      ref.read(muteStoreProvider.notifier).deleteBanUserId(f.id!);
    }
  }
}
