import 'dart:io';
import 'dart:typed_data';

import 'package:bot_toast/bot_toast.dart';
import 'package:flutter_cache_manager_dio/flutter_cache_manager_dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pixez/core/widgets/pixiv_image.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pixez/core/services/sharer.dart';
import 'package:pixez/features/novel/settings/novel_backup_service.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';
import 'package:pixez/app/theme/novel_theme.dart';
import 'package:pixez_saf/pixez_saf.dart';

class NovelStoragePage extends ConsumerStatefulWidget {
  const NovelStoragePage({super.key});

  @override
  ConsumerState<NovelStoragePage> createState() => _NovelStoragePageState();
}

class _NovelStoragePageState extends ConsumerState<NovelStoragePage> {
  int? _bytes;
  bool _clearing = false;
  bool _backupBusy = false;

  @override
  void initState() {
    super.initState();
    _loadSize();
  }

  Future<void> _loadSize() async {
    int bytes;
    try {
      final temp = await getTemporaryDirectory();
      bytes = await _dirSize(temp);
    } catch (_) {
      bytes = 0;
    }
    if (mounted) setState(() => _bytes = bytes);
  }

  Future<void> _clearCache() async {
    if (_clearing) return;
    setState(() => _clearing = true);
    final before = _bytes ?? 0;
    try {
      await pixivCacheManager?.emptyCache();
    } catch (_) {}
    try {
      final temp = await getTemporaryDirectory();
      await for (final entity in temp.list(followLinks: false)) {
        final name = entity.path.split(Platform.pathSeparator).last;
        if (name == DioCacheManager.key) continue;
        try {
          await entity.delete(recursive: true);
        } catch (_) {}
      }
    } catch (_) {}
    int next = 0;
    try {
      final temp = await getTemporaryDirectory();
      next = await _dirSize(temp);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _bytes = next;
      _clearing = false;
    });
    BotToast.showText(text: '已清理 ${_formatSize(before)} 缓存');
  }

  Future<int> _dirSize(Directory dir) async {
    if (!await dir.exists()) return 0;
    var total = 0;
    try {
      await for (final entity in dir.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is File) {
          try {
            total += await entity.length();
          } catch (_) {}
        }
      }
    } catch (_) {}
    return total;
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
  }

  String _backupFileName() {
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return 'pixiv_novel_workshop_backup_${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}${two(now.second)}.json';
  }

  Future<void> _exportBackup() async {
    if (_backupBusy) return;
    setState(() => _backupBusy = true);
    try {
      final bytes = await NovelBackupService.buildBackup();
      final name = _backupFileName();
      if (Platform.isIOS) {
        await Sharer.exportUint8List(context, bytes, name);
      } else {
        final uri = await SAFPlugin.createFile(name, 'application/json');
        if (uri == null) return;
        await SAFPlugin.writeUri(uri, bytes);
      }
      BotToast.showText(text: '备份已导出');
    } catch (e) {
      BotToast.showText(text: '备份失败：$e');
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Future<void> _restoreBackup() async {
    if (_backupBusy) return;
    setState(() => _backupBusy = true);
    try {
      final bytes = await SAFPlugin.openFile();
      if (bytes == null) return;
      final parsed = await NovelBackupService.parseAsync(
        Uint8List.fromList(bytes),
      );
      if (!mounted) return;
      final ok = await showNovelConfirmDialog(
        context,
        title: parsed.title,
        message: parsed.message,
        confirmText: '恢复',
      );
      if (!ok || !mounted) return;
      final message = await NovelBackupService.apply(ref, parsed);
      if (!mounted) return;
      BotToast.showText(text: message);
      setState(() {});
    } on FormatException catch (e) {
      BotToast.showText(text: e.message);
    } catch (e) {
      BotToast.showText(text: '恢复失败：$e');
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.novelPalette;
    final sizeText = _bytes == null ? '计算中…' : _formatSize(_bytes!);
    return Scaffold(
      appBar: AppBar(title: const Text('下载与存储')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 16, 2, 8),
            child: Text(
              '缓存',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: p.textSecondary,
              ),
            ),
          ),
          NovelFlatCard(
            margin: EdgeInsets.zero,
            radius: 18,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(
                  Icons.cleaning_services_outlined,
                  size: 18,
                  color: p.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '图片与临时缓存',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '当前占用 $sizeText',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _clearing ? null : _clearCache,
                  child: Container(
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.primarySoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _clearing ? '清理中…' : '清理',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: p.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
            child: Text(
              '数据',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: p.textSecondary,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.divider),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _dataRow(
                  title: '备份与恢复',
                  icon: Icons.backup_outlined,
                  importLabel: _backupBusy ? '处理中…' : '恢复',
                  exportLabel: _backupBusy ? '处理中…' : '备份',
                  onExport: _backupBusy ? null : _exportBackup,
                  onImport: _backupBusy ? null : _restoreBackup,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dataRow({
    required String title,
    required IconData icon,
    required String importLabel,
    required String exportLabel,
    required Future<void> Function()? onExport,
    required Future<void> Function()? onImport,
  }) {
    final p = context.novelPalette;
    Widget pill(String label, Future<void> Function()? onTap) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null ? null : () => onTap(),
        child: Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.primarySoft,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: p.primary,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: p.textPrimary),
          const SizedBox(width: 10),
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
          pill(importLabel, onImport),
          const SizedBox(width: 8),
          pill(exportLabel, onExport),
        ],
      ),
    );
  }
}
