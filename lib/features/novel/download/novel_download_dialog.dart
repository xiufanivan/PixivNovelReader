import 'dart:typed_data';

import 'package:bot_toast/bot_toast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixez/features/novel/download/novel_download_models.dart';
import 'package:pixez/features/novel/download/novel_download_service.dart';
import 'package:pixez/features/novel/download/novel_download_text.dart';
import 'package:pixez_saf/pixez_saf.dart';

typedef NovelDownloadLoader = Future<DownloadBook> Function(
  void Function(NovelDownloadProgress) report,
  NovelDownloadCancelToken cancelToken,
);

Future<void> showNovelDownloadDialog(
  BuildContext context, {
  required String heading,
  required String subtitle,
  required String defaultBaseName,
  required NovelDownloadLoader loadBook,
}) async {
  final result = await showDialog<NovelDownloadResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => NovelDownloadDialog(
      heading: heading,
      subtitle: subtitle,
      defaultBaseName: defaultBaseName,
      loadBook: loadBook,
    ),
  );
  if (result == null || !context.mounted) return;
  if (result.failedChapters.isNotEmpty) {
    await _showSkippedChaptersDialog(context, result);
    return;
  }
  BotToast.showText(text: '已保存：${result.fileName}');
}

Future<void> _showSkippedChaptersDialog(
  BuildContext context,
  NovelDownloadResult result,
) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black54,
    builder: (dialogCtx) {
      final scheme = Theme.of(dialogCtx).colorScheme;
      return AlertDialog(
        backgroundColor: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
        contentPadding: const EdgeInsets.fromLTRB(24, 14, 24, 8),
        actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: scheme.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.warning_amber_rounded,
                size: 22,
                color: scheme.onErrorContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '已保存，部分章节未下载',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '文件：${result.fileName}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '以下 ${result.failedChapters.length} 章获取失败，已跳过：',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240),
                  child: Container(
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: result.failedChapters.length,
                      separatorBuilder: (_, __) => Divider(
                        height: 1,
                        thickness: 1,
                        color: scheme.outlineVariant.withValues(alpha: 0.5),
                      ),
                      itemBuilder: (_, index) => Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Text(
                          result.failedChapters[index],
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.35,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('知道了'),
          ),
        ],
      );
    },
  );
}

class NovelDownloadResult {
  final String fileName;
  final bool isEpub;
  final List<String> failedChapters;

  const NovelDownloadResult({
    required this.fileName,
    required this.isEpub,
    this.failedChapters = const [],
  });
}

class NovelDownloadDialog extends StatefulWidget {
  final String heading;
  final String subtitle;
  final String defaultBaseName;
  final NovelDownloadLoader loadBook;

  const NovelDownloadDialog({
    super.key,
    required this.heading,
    required this.subtitle,
    required this.defaultBaseName,
    required this.loadBook,
  });

  @override
  State<NovelDownloadDialog> createState() => _NovelDownloadDialogState();
}

class _NovelDownloadDialogState extends State<NovelDownloadDialog> {
  final _controller = TextEditingController();
  final _service = NovelDownloadService();
  NovelDownloadFormat _format = NovelDownloadFormat.epub;
  NovelDownloadCancelToken? _cancelToken;
  bool _downloading = false;
  bool _cancelling = false;
  String _progressLabel = '';
  double _progress = 0;
  String? _error;
  List<String> _failedChapters = const [];

  String get _ext => _format == NovelDownloadFormat.epub ? 'epub' : 'txt';

  @override
  void initState() {
    super.initState();
    _controller.text = sanitizeFileName(
      widget.defaultBaseName,
      fallback: '未命名',
    );
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _resetFilename() {
    setState(() {
      _controller.text = sanitizeFileName(
        widget.defaultBaseName,
        fallback: '未命名',
      );
    });
  }

  String _finalBaseName() {
    var name = _controller.text.trim();
    name = name.replaceFirst(
      RegExp(r'\.(txt|epub)$', caseSensitive: false),
      '',
    );
    return sanitizeFileName(name, fallback: '未命名');
  }

  void _report(NovelDownloadProgress p) {
    if (!mounted || _cancelling) return;
    setState(() {
      _progressLabel = p.label;
      _progress = p.fraction.clamp(0.0, 1.0);
    });
  }

  void _cancelDownload() {
    if (!_downloading || _cancelling) return;
    setState(() {
      _cancelling = true;
      _progressLabel = '正在取消…';
    });
    _cancelToken?.cancel();
  }

  void _resetAfterCancel() {
    if (!mounted) return;
    setState(() {
      _downloading = false;
      _cancelling = false;
      _progressLabel = '';
      _progress = 0;
      _error = null;
      _failedChapters = const [];
      _cancelToken = null;
    });
  }

  Future<void> _start() async {
    if (_downloading) return;
    final baseName = _finalBaseName();
    final cancelToken = NovelDownloadCancelToken();
    _cancelToken = cancelToken;
    setState(() {
      _downloading = true;
      _cancelling = false;
      _error = null;
      _failedChapters = const [];
      _progressLabel = '正在准备下载…';
      _progress = 0;
    });
    try {
      final book = await widget.loadBook(_report, cancelToken);
      cancelToken.throwIfCancelled();
      if (!mounted) return;
      if (book.failedChapters.isNotEmpty) {
        setState(
          () => _failedChapters = List.unmodifiable(book.failedChapters),
        );
      }
      Uint8List bytes;
      String mime;
      if (_format == NovelDownloadFormat.epub) {
        bytes = await _service.buildEpub(
          book,
          onProgress: _report,
          cancelToken: cancelToken,
        );
        mime = 'application/epub+zip';
      } else {
        bytes = await _service.buildTxt(
          book,
          onProgress: _report,
          cancelToken: cancelToken,
        );
        mime = 'text/plain';
      }
      cancelToken.throwIfCancelled();
      if (!mounted) return;
      setState(() {
        _progressLabel = '请选择保存位置…';
        _progress = 1;
      });
      final fileName = '$baseName.$_ext';
      final uri = await SAFPlugin.createFile(fileName, mime);
      if (!mounted) return;
      cancelToken.throwIfCancelled();
      if (uri == null) {
        setState(() {
          _downloading = false;
          _cancelling = false;
          _progressLabel = '';
          _progress = 0;
          _cancelToken = null;
        });
        return;
      }
      await SAFPlugin.writeUri(uri, bytes);
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _cancelling = false;
        _cancelToken = null;
      });
      Navigator.of(context).pop(
        NovelDownloadResult(
          fileName: fileName,
          isEpub: _format == NovelDownloadFormat.epub,
          failedChapters: List.unmodifiable(_failedChapters),
        ),
      );
    } on NovelDownloadCancelled {
      if (!mounted || !identical(_cancelToken, cancelToken)) return;
      _resetAfterCancel();
      BotToast.showText(text: '已取消下载');
    } catch (e) {
      if (!mounted || !identical(_cancelToken, cancelToken)) return;
      setState(() {
        _downloading = false;
        _cancelling = false;
        _cancelToken = null;
        _error = _friendlyError(e);
      });
    }
  }

  String _friendlyError(Object e) {
    if (e is NovelDownloadException) return e.message;
    final s = e.toString();
    if (s.contains('SocketException') ||
        s.contains('XmlHttpRequest') ||
        s.contains('Failed host lookup')) {
      return '网络请求失败，请检查网络或代理设置后重试';
    }
    if (s.contains('Timeout') || s.contains('timeout')) {
      return '请求超时，请稍后重试';
    }
    return '出了点问题：${s.replaceFirst('Exception: ', '')}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_downloading,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _downloading) _cancelDownload();
      },
      child: AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        backgroundColor: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
        contentPadding: const EdgeInsets.fromLTRB(24, 14, 24, 8),
        actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.download_rounded,
                size: 22,
                color: scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.heading,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionLabel(context, '保存格式'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _formatCard(
                          context,
                          format: NovelDownloadFormat.epub,
                          icon: Icons.auto_stories_rounded,
                          title: 'EPUB',
                          hint: '电子书 · 含封面插图',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _formatCard(
                          context,
                          format: NovelDownloadFormat.txt,
                          icon: Icons.article_outlined,
                          title: 'TXT',
                          hint: '纯文本 · 体积小',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      _sectionLabel(context, '文件名'),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: _downloading ? null : _resetFilename,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          foregroundColor: scheme.primary,
                        ),
                        icon: const Icon(Icons.restart_alt_rounded, size: 16),
                        label: const Text(
                          '恢复默认',
                          style: TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  TextField(
                    controller: _controller,
                    enabled: !_downloading,
                    maxLines: 1,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      hintText: '输入文件名',
                      suffixText: '.$_ext',
                      isDense: true,
                      filled: true,
                      fillColor: scheme.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: scheme.outlineVariant),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: scheme.outlineVariant),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: scheme.primary,
                          width: 1.6,
                        ),
                      ),
                    ),
                    style: const TextStyle(fontSize: 14.5),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '扩展名会自动加上，直接修改前面的名字即可。',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  _DownloadPresence(
                    visible: _downloading,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: scheme.outlineVariant.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _progressLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                ),
                                TweenAnimationBuilder<double>(
                                  tween: Tween<double>(
                                    begin: 0,
                                    end: (_progress * 100)
                                        .clamp(0.0, 100.0)
                                        .toDouble(),
                                  ),
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, value, _) => Text(
                                    '${value.toStringAsFixed(0)}%',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: TweenAnimationBuilder<double>(
                                tween: Tween<double>(
                                  begin: 0,
                                  end: _progress.clamp(0.0, 1.0).toDouble(),
                                ),
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                builder: (context, value, _) =>
                                    LinearProgressIndicator(
                                      value: _progress <= 0 ? null : value,
                                      minHeight: 6,
                                      backgroundColor:
                                          scheme.surfaceContainerHighest,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  _DownloadPresence(
                    visible: _failedChapters.isNotEmpty,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: scheme.tertiaryContainer.withValues(
                            alpha: 0.55,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              size: 18,
                              color: scheme.onTertiaryContainer,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '已跳过 ${_failedChapters.length} 章：${_failedChapters.take(4).join('、')}${_failedChapters.length > 4 ? ' 等' : ''}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.45,
                                  color: scheme.onTertiaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  _DownloadPresence(
                    visible: _error != null,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: scheme.errorContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: 18,
                              color: scheme.onErrorContainer,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _error ?? '',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.45,
                                  color: scheme.onErrorContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          if (_downloading)
            TextButton(
              onPressed: _cancelling ? null : _cancelDownload,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 140),
                child: Text(
                  _cancelling ? '正在取消…' : '取消下载',
                  key: ValueKey<bool>(_cancelling),
                ),
              ),
            )
          else
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('取消'),
            ),
          FilledButton.icon(
            onPressed: _downloading || _cancelling ? null : _start,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: _downloading
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: scheme.onPrimary.withValues(alpha: 0.8),
                    ),
                  )
                : const Icon(Icons.download_rounded, size: 18),
            label: AnimatedSwitcher(
              duration: const Duration(milliseconds: 140),
              child: Text(
                _downloading ? (_cancelling ? '正在取消…' : '下载中…') : '开始下载',
                key: ValueKey<String>(
                  _downloading
                      ? (_cancelling ? 'cancelling' : 'downloading')
                      : 'idle',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String text) {
    final scheme = Theme.of(context).colorScheme;
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: scheme.onSurfaceVariant,
      ),
    );
  }

  Widget _formatCard(
    BuildContext context, {
    required NovelDownloadFormat format,
    required IconData icon,
    required String title,
    required String hint,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final selected = _format == format;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: selected
            ? scheme.primaryContainer.withValues(alpha: 0.55)
            : scheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: selected ? 1.6 : 1,
        ),
      ),
      child: InkWell(
        onTap: _downloading ? null : () => setState(() => _format = format),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
          child: Row(
            children: [
              Icon(
                icon,
                size: 22,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: selected ? scheme.primary : scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 18,
                color: selected ? scheme.primary : scheme.outline,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 下载弹窗内提示面板的展开/收起：高度与透明度同步过渡。
class _DownloadPresence extends StatefulWidget {
  const _DownloadPresence({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  State<_DownloadPresence> createState() => _DownloadPresenceState();
}

class _DownloadPresenceState extends State<_DownloadPresence>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      value: widget.visible ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(covariant _DownloadPresence oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible != oldWidget.visible) {
      if (widget.visible) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      excluding: !widget.visible,
      child: IgnorePointer(
        ignoring: !widget.visible,
        child: AnimatedBuilder(
          animation: _controller,
          child: widget.child,
          builder: (context, child) {
            final t = Curves.easeOutCubic.transform(_controller.value);
            return ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: t,
                child: Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset(0, 6 * (1 - t)),
                    child: child,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
