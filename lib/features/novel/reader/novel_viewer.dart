/*
 * Copyright (C) 2020. by perol_notsf, All rights reserved.
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License along with this program.
 * If not, see <http://www.gnu.org/licenses/>.
 *
 */

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:bot_toast/bot_toast.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/services.dart';
import 'package:pixez/core/widgets/user_avatar.dart';
import 'package:pixez/core/widgets/pixiv_image.dart';
import 'package:pixez/app/leader.dart';
import 'package:pixez/app/route_observer.dart';
import 'package:pixez/core/i18n.dart';
import 'package:pixez/data/models/novel_recom_response.dart';
import 'package:pixez/data/network/api_client.dart';
import 'package:pixez/features/comment/comment_page.dart';
import 'package:pixez/features/novel/bookmark/novel_bookmark_revision.dart';
import 'package:pixez/features/novel/download/novel_download_dialog.dart';
import 'package:pixez/features/novel/download/novel_download_service.dart';
import 'package:pixez/features/novel/ui/novel_ui.dart';
import 'package:pixez/features/novel/author/novel_users_page.dart';
import 'package:pixez/features/novel/reader/image_text.dart';
import 'package:pixez/features/novel/reader/novel_image_viewer.dart';
import 'package:pixez/features/novel/reader/novel_reader_blocks.dart';
import 'package:pixez/features/novel/reader/novel_search_page.dart';
import 'package:pixez/features/novel/reader/novel_reader_prefs.dart';
import 'package:pixez/features/novel/reader/novel_reader_theme.dart';
import 'package:pixez/app/theme/novel_theme_store.dart';
import 'package:pixez/features/novel/reader/novel_series_toc.dart';
import 'package:pixez/features/novel/reader/novel_store.dart';
import 'package:pixez/features/novel/shelf/novel_watch_list_notifier.dart';
import 'package:pixez/features/novel/shelf/novel_watch_seen_store.dart';

export 'package:pixez/features/novel/reader/reader_chrome.dart'
    show ReaderChromeReveal;
import 'package:pixez/core/utils/haptic_util.dart';
import 'package:pixez/core/utils/image_decode_size.dart';
import 'package:pixez/features/novel/reader/reader_chrome.dart';
import 'package:pixez/features/novel/reader/reader_directory_sheet.dart';
import 'package:pixez/features/novel/reader/reader_intro_page.dart';
import 'package:pixez/features/novel/reader/reader_settings_sheet.dart';
import 'package:pixez/data/stores/user_setting.dart';
import 'package:pixez_text_processing/pixez_text_processing.dart';
import 'package:share_plus/share_plus.dart';

part 'reader_paging_mixin.dart';
part 'reader_controls_mixin.dart';

const _readerScreenChannel = MethodChannel('pixiv_novel_reader/screen');

class NovelViewerPage extends ConsumerStatefulWidget {
  final int id;
  final Novel? novel;

  const NovelViewerPage({Key? key, required this.id, this.novel})
    : super(key: key);

  @override
  _NovelViewerPageState createState() => _NovelViewerPageState();
}

class _ChapterTarget {
  final int id;
  final String title;
  final Novel? novel;

  const _ChapterTarget({required this.id, required this.title, this.novel});
}

class _NovelViewerPageState extends ConsumerState<NovelViewerPage>
    with
        RouteAware,
        WidgetsBindingObserver,
        _ReaderPagingMixin,
        _ReaderControlsMixin {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _novelStore = ref.read(
      novelStoreProvider(widget.id, widget.novel).notifier,
    );
    Future.microtask(() => _novelStore.fetch());
    Future.microtask(_loadReaderPrefs);
    initMethod();
    _startInfoTicker();
    if (Platform.isAndroid) {
      _readerScreenChannel.setMethodCallHandler(_handleScreenCall);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeSubscribed) return;
    final route = ModalRoute.of(context);
    if (route == null) return;
    routeObserver.subscribe(this, route);
    _routeSubscribed = true;
    _routeActive = true;
  }

  @override
  void didPushNext() {
    _routeActive = false;
    _syncAutoScroll();
    _syncVolumeKeys();
  }

  @override
  void didPopNext() {
    _routeActive = true;
    _syncAutoScroll();
    _syncVolumeKeys();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (active == _appActive) return;
    _appActive = active;
    if (!active) {
      // 退到后台立即落盘，并暂停自动翻页与状态栏时钟，避免在后台继续翻页耗电。
      _saveTimer?.cancel();
      _saveProgressNow();
      _autoScrollTimer?.cancel();
      _autoScrollTimer = null;
      _infoTicker?.cancel();
      _infoTicker = null;
      return;
    }
    _startInfoTicker();
    _syncAutoScroll();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_routeSubscribed) {
      routeObserver.unsubscribe(this);
    }
    if (Platform.isAndroid) {
      _readerScreenChannel.setMethodCallHandler(null);
      _readerScreenChannel
          .invokeMethod('setVolumeKeyPageTurn', false)
          .catchError((_) {});
    }
    _saveTimer?.cancel();
    _autoScrollTimer?.cancel();
    _infoTicker?.cancel();
    if (_novelState.novelTextResponse != null) {
      _novelStore.bookPosition(_progress);
    }
    _scrollController?.removeListener(_onScroll);
    _scrollController?.dispose();
    _pageController?.dispose();
    _progressNotifier.dispose();
    _labelNotifier.dispose();
    _pageTextNotifier.dispose();
    _clockNotifier.dispose();
    _batteryNotifier.dispose();
    _chapterNotifier.dispose();
    _chromeVisibleNotifier.dispose();
    if (Platform.isAndroid) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      _readerScreenChannel
          .invokeMethod('keepScreenOn', false)
          .catchError((_) {});
      _readerScreenChannel
          .invokeMethod('setWindowBrightness', -1.0)
          .catchError((_) {});
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(novelThemeStoreProvider);
    _novelState = ref.watch(novelStoreProvider(widget.id, widget.novel));
    _maybeLoadAuxiliary();
    Widget content;
    if (_novelState.errorMessage != null) {
      content = KeyedSubtree(
        key: const ValueKey<String>('reader-error'),
        child: _buildErrorContent(context),
      );
    } else if (_novelState.novelTextResponse != null &&
        _novelState.novel != null &&
        _settingsLoaded) {
      if (!_restoredSaved) {
        _restoredSaved = true;
        if (_novelState.positionBooked &&
            _novelState.bookedOffset >= 0 &&
            _novelState.bookedOffset <= 1) {
          _progress = _novelState.bookedOffset;
          _pendingProgress = _progress;
        }
      }
      _maybeMarkWatchSeen();
      final palette = _paletteFor(context);
      _currentPalette = palette;
      if (_lastUiBrightness != palette.brightness) {
        _lastUiBrightness = palette.brightness;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _applySystemUi();
        });
      }
      content = KeyedSubtree(
        key: const ValueKey<String>('reader-content'),
        child: Theme(
          data: _buildReaderTheme(context, palette),
          child: Builder(
            builder: (ctx) {
              // 被全屏页面（评论、搜索等）覆盖时保持已有阅读器子树，
              // 不再订阅键盘动画期间的 MediaQuery 变化，避免离屏整页重建。
              final onstage = TickerMode.valuesOf(ctx).enabled;
              if (!onstage && _cachedReaderTree != null) {
                return _cachedReaderTree!;
              }
              final media = MediaQuery.of(ctx);
              final scaffold = _buildReaderScaffold(ctx, palette);
              _cachedReaderTree = MediaQuery(
                data: media.copyWith(viewInsets: EdgeInsets.zero),
                child: scaffold,
              );
              return _cachedReaderTree!;
            },
          ),
        ),
      );
    } else {
      content = KeyedSubtree(
        key: const ValueKey<String>('reader-loading'),
        child: Scaffold(
          appBar: AppBar(elevation: 0.0, backgroundColor: Colors.transparent),
          body: const Center(child: CircularProgressIndicator()),
        ),
      );
    }
    return NovelFadeSwitcher(child: content);
  }

  void _maybeMarkWatchSeen() {
    if (_watchSeenMarked) return;
    final novel = _novelState.novel;
    if (_novelState.novelTextResponse == null || novel == null) return;
    _watchSeenMarked = true;
    final seriesId = novel.series.id;
    if (seriesId == null) return;
    Future.microtask(() {
      if (!mounted) return;
      final watched = ref.read(novelWatchListStoreProvider).series;
      for (final item in watched) {
        if (item.id == seriesId && item.latestContentId == widget.id) {
          ref.read(novelWatchSeenStoreProvider.notifier).markSeenSeries(item);
          break;
        }
      }
    });
  }

  ThemeData _buildReaderTheme(BuildContext context, NovelReaderPalette pal) {
    final base = Theme.of(context);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: pal.accent,
          brightness: pal.brightness,
        ).copyWith(
          primary: pal.accent,
          onPrimary: pal.brightness == Brightness.dark
              ? const Color(0xFF08120F)
              : Colors.white,
          secondary: pal.accentAlt,
          onSecondary: pal.brightness == Brightness.dark
              ? const Color(0xFF1A1206)
              : Colors.white,
          surface: pal.surface,
          onSurface: pal.heading,
          surfaceContainerLowest: pal.background,
          surfaceContainerLow: pal.surface,
          surfaceContainer: pal.surface,
          surfaceContainerHigh: pal.surface,
          surfaceContainerHighest: pal.surface,
          onSurfaceVariant: pal.secondary,
          outline: pal.divider,
          outlineVariant: pal.divider,
          surfaceTint: Colors.transparent,
        );
    return base.copyWith(
      scaffoldBackgroundColor: pal.background,
      canvasColor: pal.background,
      cardColor: pal.surface,
      dialogTheme: DialogThemeData(backgroundColor: pal.surface),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: pal.surface),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: pal.text,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      colorScheme: scheme,
      textTheme: base.textTheme.apply(
        bodyColor: pal.text,
        displayColor: pal.text,
      ),
      iconTheme: IconThemeData(color: pal.text),
    );
  }

  Widget _buildReaderScaffold(BuildContext context, NovelReaderPalette pal) {
    _maybeLoadAuxiliary();
    final media = MediaQuery.of(context);
    final size = media.size;
    if (media.padding.top > 0) _stableTop = media.padding.top;
    if (media.padding.bottom > 0) _stableBottom = media.padding.bottom;
    _lastViewportHeight = size.height;
    _ensureLayout(context, pal, size, _stableTop, _stableBottom);
    if (_pendingProgress != null) _scheduleRestore();

    Widget body = _settings.paged
        ? _buildPagedBody(context, pal, size)
        : _buildScrollBody(context, pal, size);
    _schedulePreload();

    return Scaffold(
      backgroundColor: pal.background,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned.fill(
            child: MediaQuery(
              data: media.copyWith(textScaler: TextScaler.noScaling),
              child: body,
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ValueListenableBuilder<bool>(
              valueListenable: _chromeVisibleNotifier,
              child: _buildAppbar(context, pal),
              builder: (context, visible, child) => ReaderChromeReveal(
                visible: visible,
                hiddenOffset: const Offset(0, -0.22),
                child: child!,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                ValueListenableBuilder<bool>(
                  valueListenable: _chromeVisibleNotifier,
                  child: ReaderInfoBar(
                    title: _novelState.novel?.title ?? '',
                    palette: pal,
                    bottomPadding: _stableBottom,
                    progressListenable: _progressNotifier,
                    pageListenable: _pageTextNotifier,
                    clockListenable: _clockNotifier,
                    batteryListenable: _batteryNotifier,
                  ),
                  builder: (context, chromeVisible, child) =>
                      ReaderChromeReveal(
                        visible: !chromeVisible,
                        hiddenOffset: const Offset(0, 0.35),
                        child: child!,
                      ),
                ),
                if (_blocks.isNotEmpty)
                  ValueListenableBuilder<bool>(
                    valueListenable: _chromeVisibleNotifier,
                    child: _buildProgressOverlay(context, pal),
                    builder: (context, chromeVisible, child) =>
                        ReaderChromeReveal(
                          visible: chromeVisible,
                          hiddenOffset: const Offset(0, 0.12),
                          child: child!,
                        ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressOverlay(BuildContext context, NovelReaderPalette pal) {
    if (_blocks.isEmpty) return const SizedBox.shrink();
    return ReaderProgressBar(
      progressListenable: _progressNotifier,
      labelListenable: _labelNotifier,
      palette: pal,
      bottomPadding: _stableBottom,
      onJump: _jumpToProgress,
      onToc: () => _showDirectory(context, pal),
      onSettings: () => _showSettings(context, pal),
      onSearch: () => _openSearch(context),
      onComments: () {
        Leader.push(
          context,
          CommentPage(id: widget.id, type: CommentArtWorkType.NOVEL),
        );
      },
    );
  }

  AppBar _buildAppbar(BuildContext context, NovelReaderPalette pal) {
    final novel = _novelState.novel!;
    return AppBar(
      elevation: 0.0,
      scrolledUnderElevation: 0.0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: pal.surface,
      foregroundColor: pal.heading,
      toolbarHeight: 56,
      titleSpacing: 0,
      shape: Border(bottom: BorderSide(color: pal.divider, width: 1)),
      leading: IconButton(
        icon: Icon(Icons.arrow_back_rounded, color: pal.heading),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            novel.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14.5,
              color: pal.heading,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 1),
          ValueListenableBuilder<String>(
            valueListenable: _chapterNotifier,
            builder: (context, chapter, _) => Text(
              chapter.isEmpty
                  ? novel.user.name
                  : '${novel.user.name} · $chapter',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                color: pal.secondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
      actions: <Widget>[
        IconButton(
          tooltip: '下载',
          constraints: const BoxConstraints.tightFor(width: 40, height: 56),
          padding: EdgeInsets.zero,
          onPressed: () {
            showNovelDownloadDialog(
              context,
              heading: '下载小说',
              subtitle: novel.title,
              defaultBaseName: novel.title,
              loadBook: (report, cancelToken) =>
                  NovelDownloadService().fetchSingleBook(
                    widget.id,
                    onProgress: report,
                    cancelToken: cancelToken,
                  ),
            );
          },
          icon: Icon(Icons.download_rounded, color: pal.heading),
        ),
        IconButton(
          tooltip: novel.isBookmarked ? '取消收藏' : '收藏',
          constraints: const BoxConstraints.tightFor(width: 40, height: 56),
          padding: EdgeInsets.zero,
          onPressed: _toggleNovelBookmark,
          icon: NovelBookmarkIcon(
            active: novel.isBookmarked,
            size: 24,
            activeColor: pal.accent,
            inactiveColor: pal.heading,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 2, right: 10),
          child: Center(
            child: PainterAvatar(
              url: novel.user.profileImageUrls.medium,
              id: novel.user.id,
              size: const Size(30, 30),
              onTap: () {
                Leader.push(context, NovelUsersPage(id: novel.user.id));
              },
            ),
          ),
        ),
      ],
    );
  }

  void _markInteractivePointerDown(PointerDownEvent _) {
    _interactiveTapDown = true;
  }

  Widget _guardInteractiveTap(Widget child) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _markInteractivePointerDown,
      child: child,
    );
  }

  void _onPointerDown(PointerDownEvent event) {
    _pointerDown = event.localPosition;
    _pointerDownAt = DateTime.now();
    _tapSuppressed = _interactiveTapDown;
    _interactiveTapDown = false;
  }

  bool _isTap(PointerUpEvent event) {
    final suppressed = _tapSuppressed;
    _tapSuppressed = false;
    _interactiveTapDown = false;
    final down = _pointerDown;
    final at = _pointerDownAt;
    _pointerDown = null;
    _pointerDownAt = null;
    if (suppressed || down == null || at == null) return false;
    final moved = (event.localPosition - down).distance;
    final elapsed = DateTime.now().difference(at).inMilliseconds;
    return moved < 14 && elapsed < 420;
  }

  void _scheduleHeaderMeasure() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _settings.paged) return;
      final box = _headerKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null) return;
      final h = box.size.height;
      if ((h - _headerHeight).abs() > 0.5) {
        _headerHeight = h;
        _updateProgressFromScroll();
      }
    });
  }

  Widget _buildScrollBody(
    BuildContext context,
    NovelReaderPalette pal,
    Size size,
  ) {
    final controller = _scrollController;
    _scheduleHeaderMeasure();
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      onPointerUp: (event) {
        if (!_isTap(event)) return;
        _toggleChrome();
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification is UserScrollNotification &&
              notification.direction != ScrollDirection.idle) {
            _clearSearchHighlight();
          }
          // 进度更新统一由 ScrollController 监听负责，避免重复计算。
          return false;
        },
        child: CustomScrollView(
          controller: controller,
          slivers: [
            SliverToBoxAdapter(
              child: KeyedSubtree(
                key: _headerKey,
                child: ReaderIntroHeader(
                  novel: _novelState.novel!,
                  palette: pal,
                  stableTop: _stableTop,
                  onSelectionChanged: (value) => _selectedText = value,
                  onInteractivePointerDown: () {
                    _interactiveTapDown = true;
                  },
                  contextMenuBuilder: (ctx, state) =>
                      _buildSelectionMenu(state, ctx),
                ),
              ),
            ),
            SliverVariedExtentList(
              delegate: SliverChildBuilderDelegate(
                (ctx, index) => RepaintBoundary(
                  child: _buildVerticalBlock(ctx, index, pal),
                ),
                childCount: _blocks.length,
              ),
              itemExtentBuilder: (index, _) =>
                  index < _blockHeights.length ? _blockHeights[index] : 80.0,
            ),
            SliverToBoxAdapter(child: _buildFooter(context, pal)),
          ],
        ),
      ),
    );
  }

  Widget _buildVerticalBlock(
    BuildContext context,
    int index,
    NovelReaderPalette pal,
  ) {
    if (index >= _blocks.length || index >= _blockHeights.length) {
      return const SizedBox.shrink();
    }
    final block = _blocks[index];
    final base = _baseStyle(context, pal);
    final chapterStyle = base.copyWith(
      fontWeight: FontWeight.w700,
      fontSize: _settings.fontSize * 1.18,
      color: pal.heading,
    );
    final jumpStyle = base.copyWith(color: pal.accent);
    final height = _blockHeights[index];
    final spacing = _settings.paragraphSpacing;
    int? highlightStart;
    int? highlightEnd;
    if (_searchBlockIndex == index &&
        _searchStart != null &&
        _searchEnd != null) {
      final from = _searchStart!.clamp(0, block.text.length);
      final to = _searchEnd!.clamp(from, block.text.length);
      if (from < to) {
        highlightStart = from;
        highlightEnd = to;
      }
    }
    final highlightColor = pal.accent.withValues(alpha: 0.28);
    Widget child;
    switch (block.type) {
      case ReaderBlockType.spacer:
        child = const SizedBox.shrink();
        break;
      case ReaderBlockType.image:
        final imageHeight = _imageHeightFor(_lastViewportHeight);
        child = Padding(
          padding: EdgeInsets.only(bottom: spacing),
          child: _buildImageBlock(context, block.imageUrl, pal, imageHeight),
        );
        break;
      case ReaderBlockType.chapterTitle:
        child = Padding(
          padding: EdgeInsets.only(bottom: spacing),
          child: highlightStart == null
              ? Text(
                  block.text,
                  style: chapterStyle,
                  strutStyle: _paragraphStrut(chapterStyle),
                )
              : Text.rich(
                  _plainHighlightSpan(
                    block.text,
                    highlightStart: highlightStart,
                    highlightEnd: highlightEnd,
                    highlightColor: highlightColor,
                  ),
                  style: chapterStyle,
                  strutStyle: _paragraphStrut(chapterStyle),
                ),
        );
        break;
      case ReaderBlockType.jumpUri:
        child = Padding(
          padding: EdgeInsets.only(bottom: spacing),
          child: _guardInteractiveTap(
            Text.rich(
              _spansGenerator.novelSpansDatatoInlineSpan(
                context,
                block.data ?? NovelSpansData(NovelSpansType.normal, block.text),
              ),
              style: jumpStyle,
              textHeightBehavior: const TextHeightBehavior(
                applyHeightToLastDescent: true,
              ),
            ),
          ),
        );
        break;
      default:
        child = Padding(
          padding: EdgeInsets.only(bottom: spacing),
          child: SelectionArea(
            onSelectionChanged: (value) {
              _selectedText = value?.plainText ?? '';
            },
            contextMenuBuilder: (ctx, editableTextState) =>
                _buildSelectionMenu(editableTextState, ctx),
            child: Text.rich(
              _paragraphSpan(
                context,
                block.spans,
                block.text,
                highlightStart: highlightStart,
                highlightEnd: highlightEnd,
                highlightColor: highlightColor,
              ),
              style: base,
              strutStyle: _paragraphStrut(base),
              textHeightBehavior: const TextHeightBehavior(
                applyHeightToLastDescent: true,
              ),
            ),
          ),
        );
        break;
    }
    return SizedBox(
      height: height,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: _settings.margin),
        child: Align(alignment: Alignment.topLeft, child: child),
      ),
    );
  }

  Widget _buildImageBlock(
    BuildContext context,
    String? url,
    NovelReaderPalette pal,
    double height,
  ) {
    final image = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: url == null || url.isEmpty
          ? null
          : () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => NovelImageViewerPage(imageUrl: url),
                ),
              );
            },
      onLongPress: url == null || url.isEmpty
          ? null
          : () => saveNovelImage(context, url),
      child: Container(
        height: height,
        width: double.infinity,
        alignment: Alignment.center,
        child: url == null || url.isEmpty
            ? Icon(Icons.broken_image_outlined, color: pal.secondary, size: 40)
            : PixivImage(
                url,
                width: double.infinity,
                height: height,
                fit: BoxFit.contain,
              ),
      ),
    );
    return url == null || url.isEmpty ? image : _guardInteractiveTap(image);
  }

  Widget _buildPagedBody(
    BuildContext context,
    NovelReaderPalette pal,
    Size size,
  ) {
    final controller = _pageController;
    if (_blocks.isEmpty) {
      return Center(
        child: Text(
          '这篇小说没有可显示的正文',
          style: TextStyle(color: pal.secondary, fontSize: 14),
        ),
      );
    }
    if (controller == null || _pages.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    final topInset = _pageTopInset(_stableTop);
    final bottomInset = _pageBottomInset(_stableBottom);
    final base = _baseStyle(context, pal);
    final chapterStyle = base.copyWith(
      fontWeight: FontWeight.w700,
      fontSize: _settings.fontSize * 1.18,
      color: pal.heading,
    );
    final jumpStyle = base.copyWith(color: pal.accent);
    return PageView.builder(
      controller: controller,
      itemCount: _pages.length + 1,
      onPageChanged: _onPageChanged,
      itemBuilder: (ctx, pageIndex) {
        Widget pageWidget;
        if (pageIndex == 0) {
          pageWidget = _buildIntroPage(ctx, pal, size);
        } else {
          final page = _pages[pageIndex - 1];
          pageWidget = Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _onPointerDown,
            onPointerUp: (event) {
              if (!_isTap(event)) return;
              final w = size.width;
              final x = event.localPosition.dx;
              if (x < w * 0.3) {
                _prevPage();
              } else if (x > w * 0.7) {
                _nextPage();
              } else {
                _toggleChrome();
              }
            },
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                _settings.margin,
                topInset,
                _settings.margin,
                bottomInset,
              ),
              child: SelectionArea(
                onSelectionChanged: (value) {
                  _selectedText = value?.plainText ?? '';
                },
                contextMenuBuilder: (ctx, editableTextState) =>
                    _buildSelectionMenu(editableTextState, ctx),
                child: ClipRect(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: _buildPageChildren(
                      ctx,
                      page,
                      base,
                      chapterStyle,
                      jumpStyle,
                      pal,
                    ),
                  ),
                ),
              ),
            ),
          );
        }
        return _wrapPageAnimation(
          controller,
          pageIndex,
          RepaintBoundary(child: pageWidget),
        );
      },
    );
  }

  Widget _wrapPageAnimation(
    PageController controller,
    int pageIndex,
    Widget child,
  ) {
    if (_settings.pageAnimation != NovelPageAnimation.fade) return child;
    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, child) {
        var position = controller.initialPage.toDouble();
        if (controller.hasClients && controller.position.haveDimensions) {
          position = controller.page ?? position;
        }
        final distance = (position - pageIndex).abs().clamp(0.0, 1.0);
        return Opacity(opacity: 1.0 - distance, child: child);
      },
    );
  }

  Widget _buildIntroPage(
    BuildContext context,
    NovelReaderPalette pal,
    Size size,
  ) {
    final novel = _novelState.novel;
    if (novel == null) return const SizedBox.shrink();
    return ReaderIntroPage(
      novel: novel,
      palette: pal,
      stableTop: _stableTop,
      stableBottom: _stableBottom,
      onPrevPage: _prevPage,
      onNextPage: _nextPage,
      onToggleChrome: _toggleChrome,
      onSelectionChanged: (value) => _selectedText = value,
      contextMenuBuilder: (ctx, state) => _buildSelectionMenu(state, ctx),
    );
  }

  NovelSpansData _sliceSpanData(NovelSpansData span, String text) {
    return NovelSpansData(span.type, text, uri: span.uri);
  }

  InlineSpan _highlightedPiece(
    BuildContext context,
    NovelSpansData span,
    String text,
    Color background,
  ) {
    return TextSpan(
      style: TextStyle(backgroundColor: background, height: 1.2),
      children: [
        _spansGenerator.novelSpansDatatoInlineSpan(
          context,
          _sliceSpanData(span, text),
        ),
      ],
    );
  }

  TextSpan _paragraphSpan(
    BuildContext context,
    List<NovelSpansData> spans,
    String fallbackText, {
    int? highlightStart,
    int? highlightEnd,
    Color? highlightColor,
  }) {
    final effective = spans.isNotEmpty
        ? spans
        : [NovelSpansData(NovelSpansType.normal, fallbackText)];
    if (highlightStart == null ||
        highlightEnd == null ||
        highlightColor == null ||
        highlightEnd <= highlightStart) {
      return TextSpan(
        children: effective
            .map(
              (span) =>
                  _spansGenerator.novelSpansDatatoInlineSpan(context, span),
            )
            .toList(growable: false),
      );
    }
    final children = <InlineSpan>[];
    var offset = 0;
    for (final span in effective) {
      final text = span.text;
      final length = text.length;
      final spanStart = offset;
      final spanEnd = offset + length;
      final from = math.max(highlightStart, spanStart);
      final to = math.min(highlightEnd, spanEnd);
      if (from >= to) {
        children.add(_spansGenerator.novelSpansDatatoInlineSpan(context, span));
      } else {
        final localFrom = from - spanStart;
        final localTo = to - spanStart;
        if (localFrom > 0) {
          children.add(
            _spansGenerator.novelSpansDatatoInlineSpan(
              context,
              _sliceSpanData(span, text.substring(0, localFrom)),
            ),
          );
        }
        children.add(
          _highlightedPiece(
            context,
            span,
            text.substring(localFrom, localTo),
            highlightColor,
          ),
        );
        if (localTo < length) {
          children.add(
            _spansGenerator.novelSpansDatatoInlineSpan(
              context,
              _sliceSpanData(span, text.substring(localTo)),
            ),
          );
        }
      }
      offset += length;
    }
    return TextSpan(children: children);
  }

  TextSpan _plainHighlightSpan(
    String text, {
    int? highlightStart,
    int? highlightEnd,
    Color? highlightColor,
  }) {
    if (highlightStart == null ||
        highlightEnd == null ||
        highlightColor == null ||
        highlightEnd <= highlightStart) {
      return TextSpan(text: text);
    }
    final start = highlightStart.clamp(0, text.length);
    final end = highlightEnd.clamp(start, text.length);
    if (start >= end) return TextSpan(text: text);
    return TextSpan(
      children: [
        if (start > 0) TextSpan(text: text.substring(0, start)),
        TextSpan(
          text: text.substring(start, end),
          style: TextStyle(backgroundColor: highlightColor, height: 1.2),
        ),
        if (end < text.length) TextSpan(text: text.substring(end)),
      ],
    );
  }

  List<Widget> _buildPageChildren(
    BuildContext context,
    NovelPage page,
    TextStyle base,
    TextStyle chapterStyle,
    TextStyle jumpStyle,
    NovelReaderPalette pal,
  ) {
    final children = <Widget>[];
    final highlightColor = pal.accent.withValues(alpha: 0.28);
    for (var i = 0; i < page.chunks.length; i++) {
      final chunk = page.chunks[i];
      int? highlightStart;
      int? highlightEnd;
      if (_searchBlockIndex == chunk.blockIndex &&
          _searchStart != null &&
          _searchEnd != null) {
        final from = math.max(0, _searchStart! - chunk.startOffset);
        final to = math.min(chunk.text.length, _searchEnd! - chunk.startOffset);
        if (from < to) {
          highlightStart = from;
          highlightEnd = to;
        }
      }
      if (i > 0) {
        final prev = page.chunks[i - 1];
        if (prev.blockIndex != chunk.blockIndex ||
            prev.type != ReaderBlockType.spacer) {
          children.add(SizedBox(height: _settings.paragraphSpacing));
        }
      }
      switch (chunk.type) {
        case ReaderBlockType.image:
          children.add(
            _buildImageBlock(
              context,
              chunk.imageUrl,
              pal,
              _imageHeightFor(_lastViewportHeight),
            ),
          );
          break;
        case ReaderBlockType.chapterTitle:
          children.add(
            highlightStart == null
                ? Text(
                    chunk.text,
                    style: chapterStyle,
                    strutStyle: _paragraphStrut(chapterStyle),
                  )
                : Text.rich(
                    _plainHighlightSpan(
                      chunk.text,
                      highlightStart: highlightStart,
                      highlightEnd: highlightEnd,
                      highlightColor: highlightColor,
                    ),
                    style: chapterStyle,
                    strutStyle: _paragraphStrut(chapterStyle),
                  ),
          );
          break;
        case ReaderBlockType.jumpUri:
          children.add(
            _guardInteractiveTap(
              Text.rich(
                _spansGenerator.novelSpansDatatoInlineSpan(
                  context,
                  chunk.data ??
                      NovelSpansData(NovelSpansType.normal, chunk.text),
                ),
                style: jumpStyle,
                textHeightBehavior: const TextHeightBehavior(
                  applyHeightToLastDescent: true,
                ),
              ),
            ),
          );
          break;
        default:
          children.add(
            Text.rich(
              _paragraphSpan(
                context,
                chunk.spans,
                chunk.text,
                highlightStart: highlightStart,
                highlightEnd: highlightEnd,
                highlightColor: highlightColor,
              ),
              style: base,
              strutStyle: _paragraphStrut(base),
              textHeightBehavior: const TextHeightBehavior(
                applyHeightToLastDescent: true,
              ),
            ),
          );
          break;
      }
    }
    return children;
  }

  Widget _buildFooter(BuildContext context, NovelReaderPalette pal) {
    final prev = _prevTarget();
    final next = _nextTarget();
    final bottomSpace = _stableBottom + 46.0;
    if (prev == null && next == null) {
      return SizedBox(height: bottomSpace);
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 8, 16, bottomSpace),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '已读完本章',
            textAlign: TextAlign.center,
            style: TextStyle(color: pal.secondary, fontSize: 13),
          ),
          const SizedBox(height: 8),
          if (next != null)
            FilledButton.icon(
              onPressed: () => _openTarget(next),
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: Text(
                '下一章：${next.title}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          if (prev != null) ...[
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => _openTarget(prev),
              child: Text(
                '上一章：${prev.title}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorContent(BuildContext context) {
    return Scaffold(
      appBar: AppBar(elevation: 0.0),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(':(', style: Theme.of(context).textTheme.headlineMedium),
            TextButton(
              onPressed: () => _novelStore.fetch(),
              child: Text(I18n.of(context).retry),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text('${_novelState.errorMessage}'),
            ),
          ],
        ),
      ),
    );
  }

  AdaptiveTextSelectionToolbar _buildSelectionMenu(
    SelectableRegionState editableTextState,
    BuildContext context,
  ) {
    final List<ContextMenuButtonItem> buttonItems =
        editableTextState.contextMenuButtonItems;
    if (supportTranslate) {
      buttonItems.insert(
        buttonItems.length,
        ContextMenuButtonItem(
          label: I18n.of(context).translate,
          onPressed: () async {
            final selectionText = _selectedText;
            if (Platform.isIOS) {
              final box = context.findRenderObject() as RenderBox?;
              final pos = box != null
                  ? box.localToGlobal(Offset.zero) & box.size
                  : null;
              SharePlus.instance.share(
                ShareParams(text: selectionText, sharePositionOrigin: pos),
              );
              return;
            }
            await SupportorPlugin.start(selectionText);
            ContextMenuController.removeAny();
          },
        ),
      );
    }
    return AdaptiveTextSelectionToolbar.buttonItems(
      anchors: editableTextState.contextMenuAnchors,
      buttonItems: buttonItems,
    );
  }

  Future<void> _showSettings(
    BuildContext context,
    NovelReaderPalette pal,
  ) async {
    _settingsSheetOpen = true;
    _syncVolumeKeys();
    try {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (sheetContext) => ReaderSettingsSheet(
          initialSettings: _settings,
          palette: pal,
          onApply: (next, {relayout = false, save = true}) {
            if (!mounted) return;
            if (relayout) _pendingProgress = _progress;
            final wasPaged = _settings.paged;
            setState(() {
              _settings = next;
              if (relayout && next.paged && !wasPaged) {
                _pageController?.dispose();
                _pageController = null;
              }
            });
            if (save) NovelReaderPrefs.save(next);
            _applyKeepScreenOn();
            _applySystemUi();
            _applyBrightness();
            _syncAutoScroll();
            _syncVolumeKeys();
          },
        ),
      );
    } finally {
      _settingsSheetOpen = false;
      _syncVolumeKeys();
    }
  }

  Future<void> _showDirectory(
    BuildContext context,
    NovelReaderPalette pal,
  ) async {
    if (_novelState.novel?.series.id != null &&
        _seriesChapters.isEmpty &&
        !_tocLoading) {
      await _loadSeriesToc();
    }
    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      backgroundColor: pal.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => ReaderDirectorySheet(
        palette: pal,
        seriesChapters: _seriesChapters,
        currentId: widget.id,
        blocks: _blocks,
        currentBlockIndex: _currentBlockIndex,
        onSelectSeries: (n) =>
            _openTarget(_ChapterTarget(id: n.id, title: n.title, novel: n)),
        onJumpProgress: _jumpToProgress,
      ),
    );
  }
}
