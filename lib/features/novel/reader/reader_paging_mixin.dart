part of 'novel_viewer.dart';

class _ReaderLayoutCacheEntry {
  final List<NovelPage>? pages;
  final List<double>? heights;
  final List<double>? prefix;

  const _ReaderLayoutCacheEntry({this.pages, this.heights, this.prefix});
}

/// 保留最近几章的分页/高度结果，重新进入同一章或返回相同排版时直接复用。
class _ReaderLayoutCache {
  static const int _maxEntries = 4;
  static final Map<String, _ReaderLayoutCacheEntry> _entries = {};

  static _ReaderLayoutCacheEntry? get(String key) {
    final entry = _entries.remove(key);
    if (entry != null) _entries[key] = entry;
    return entry;
  }

  static void put(String key, _ReaderLayoutCacheEntry entry) {
    _entries.remove(key);
    _entries[key] = entry;
    while (_entries.length > _maxEntries) {
      _entries.remove(_entries.keys.first);
    }
  }
}

mixin _ReaderPagingMixin on ConsumerState<NovelViewerPage> {
  ScrollController? _scrollController;
  PageController? _pageController;
  late NovelStore _novelStore;
  NovelState _novelState = const NovelState();
  final NovelSpansGenerator _spansGenerator = NovelSpansGenerator();
  final GlobalKey _headerKey = GlobalKey();

  bool supportTranslate = false;
  String _selectedText = '';
  int? _searchBlockIndex;
  int? _searchStart;
  int? _searchEnd;
  bool _searchJumping = false;

  NovelReaderSettings _settings = const NovelReaderSettings();
  bool _settingsLoaded = false;
  bool _routeSubscribed = false;
  bool _routeActive = true;
  bool _appActive = true;
  bool _settingsSheetOpen = false;

  // Content / layout
  List<NovelSpansData>? _sourceSpans;
  List<ReaderBlock> _blocks = [];
  List<double> _blockHeights = [];
  List<double> _blockPrefix = const [];
  List<NovelPage> _pages = [];
  String _layoutKey = '';
  double _stableTop = 0;
  double _stableBottom = 0;
  double _headerHeight = 0;
  double _lastViewportHeight = 600;

  // Progress
  double _progress = 0;
  double? _pendingProgress;
  int _currentBlockIndex = 0;
  int _currentPage = 0;
  bool _restoredSaved = false;
  bool _restoreScheduled = false;
  final ValueNotifier<double> _progressNotifier = ValueNotifier<double>(0);
  final ValueNotifier<String> _labelNotifier = ValueNotifier<String>('');
  final ValueNotifier<String> _pageTextNotifier = ValueNotifier<String>('');
  final ValueNotifier<String> _clockNotifier = ValueNotifier<String>('');
  final ValueNotifier<String> _batteryNotifier = ValueNotifier<String>('');
  final ValueNotifier<String> _chapterNotifier = ValueNotifier<String>('');
  Timer? _infoTicker;

  // Chrome / system UI
  final ValueNotifier<bool> _chromeVisibleNotifier = ValueNotifier<bool>(false);
  DateTime _lastScrollUiAt = DateTime.fromMillisecondsSinceEpoch(0);
  static const Duration _scrollUiInterval = Duration(milliseconds: 100);
  Brightness? _lastUiBrightness;
  Offset? _pointerDown;
  DateTime? _pointerDownAt;
  bool _tapSuppressed = false;
  bool _interactiveTapDown = false;
  bool _watchSeenMarked = false;

  // Series TOC / auto-scroll
  bool _tocRequested = false;
  bool _tocLoading = false;
  List<Novel> _seriesChapters = [];
  Timer? _saveTimer;
  Timer? _autoScrollTimer;

  // Preload nearby images for smoother page turns / scrolling.
  final Set<String> _preloadedImageUrls = {};
  bool _preloadScheduled = false;
  String _preloadAnchor = '';

  NovelReaderPalette _currentPalette = NovelReaderPalette.white;
  Widget? _cachedReaderTree;

  NovelReaderPalette _paletteFor(BuildContext context) {
    final night = Theme.of(context).brightness == Brightness.dark;
    final settings = ref.read(novelThemeStoreProvider);
    final preset = night
        ? novelNightPresetFor(settings.nightId)
        : novelDayPresetFor(settings.dayId);
    return NovelReaderPalette.fromNovelPalette(
      preset.palette,
      background: settings.readerBackgroundFor(night),
      text: settings.readerTextFor(night),
    );
  }

  void _updatePageNotifier() {
    String text = '';
    if (_settings.paged) {
      if (_pages.isNotEmpty) {
        final total = _pages.length + 1;
        text = '第 ${_currentPage + 1}/$total 页';
      }
    } else if (_blockHeights.isNotEmpty && _lastViewportHeight > 0) {
      final pageHeight = math.max(
        120.0,
        _lastViewportHeight -
            _pageTopInset(_stableTop) -
            _pageBottomInset(_stableBottom),
      );
      final totalHeight = _totalBlockHeight();
      final total = math.max(1, (totalHeight / pageHeight).ceil());
      final rawOffset = _scrollController?.hasClients == true
          ? _scrollController!.offset - _headerHeight
          : totalHeight * _progress;
      final offset = rawOffset.clamp(0.0, totalHeight);
      final current = (offset / pageHeight).floor().clamp(0, total - 1) + 1;
      text = '第 $current/$total 页';
    }
    if (_pageTextNotifier.value != text) _pageTextNotifier.value = text;
    _updateChapterNotifier();
  }

  void _updateChapterNotifier() {
    final chapter = _chapterLabelForBlock(_currentBlockIndex);
    if (_chapterNotifier.value != chapter) _chapterNotifier.value = chapter;
  }

  Future<void> _loadSeriesToc() async {
    final sid = _novelState.novel?.series.id;
    if (sid == null || _tocLoading) return;
    _tocLoading = true;
    try {
      final list = await NovelSeriesTocService.fetch(sid);
      if (mounted) {
        setState(() => _seriesChapters = list);
        _updateChapterNotifier();
        _labelNotifier.value = _progressLabel();
      }
    } catch (_) {
      // Directory falls back to in-novel sections.
    } finally {
      _tocLoading = false;
    }
  }

  void _maybeLoadAuxiliary() {
    if (!_tocRequested && _novelState.novel?.series.id != null) {
      _tocRequested = true;
      Future.microtask(_loadSeriesToc);
    }
  }

  void _ensureBlocks() {
    if (identical(_sourceSpans, _novelState.spans)) return;
    _sourceSpans = _novelState.spans;
    _blocks = NovelPaginator.buildBlocks(_novelState.spans);
    _layoutKey = '';
  }

  TextStyle _baseStyle(BuildContext context, NovelReaderPalette pal) {
    return Theme.of(context).textTheme.bodyLarge!.copyWith(
      fontSize: _settings.fontSize,
      height: _settings.lineHeight,
      color: pal.text,
      fontWeight: FontWeight.w400,
    );
  }

  StrutStyle _paragraphStrut(TextStyle style) {
    return StrutStyle.fromTextStyle(style, forceStrutHeight: true);
  }

  double _imageHeightFor(double screenHeight) {
    return (screenHeight * 0.42).clamp(160.0, 320.0);
  }

  double _spacerHeight() => 16.0;

  // 正文排版固定按沉浸布局计算；呼出顶栏/底栏时直接覆盖在正文上，不重新分页。
  double _pageTopInset(double safeTop) => safeTop + 10;

  double _pageBottomInset(double safeBottom) => safeBottom + 38;

  void _ensureLayout(
    BuildContext context,
    NovelReaderPalette pal,
    Size size,
    double safeTop,
    double safeBottom,
  ) {
    _ensureBlocks();
    if (_blocks.isEmpty) {
      _pages = const [
        NovelPage(chunks: [], startBlockIndex: 0, endBlockIndex: 0),
      ];
      _blockHeights = [];
      _blockPrefix = const [];
      return;
    }
    final width = math.max(120.0, size.width - _settings.margin * 2);
    final topInset = _pageTopInset(safeTop);
    final bottomInset = _pageBottomInset(safeBottom);
    final pageHeight = math.max(120.0, size.height - topInset - bottomInset);
    final base = _baseStyle(context, pal);
    final chapterStyle = base.copyWith(
      fontWeight: FontWeight.w700,
      fontSize: _settings.fontSize * 1.18,
      color: pal.heading,
    );
    final jumpStyle = base.copyWith(color: pal.accent);
    final imageHeight = _imageHeightFor(size.height);
    final key = [
      _settings.paged ? 'p' : 's',
      size.width.toStringAsFixed(1),
      size.height.toStringAsFixed(1),
      safeTop.toStringAsFixed(1),
      safeBottom.toStringAsFixed(1),
      _settings.fontSize.toStringAsFixed(2),
      _settings.lineHeight.toStringAsFixed(2),
      _settings.margin.toStringAsFixed(1),
      _settings.paragraphSpacing.toStringAsFixed(1),
      _blocks.length,
    ].join('|');
    if (_layoutKey == key) return;
    _layoutKey = key;
    final cacheKey = '${widget.id}|$key';
    final cachedLayout = _ReaderLayoutCache.get(cacheKey);
    if (_settings.paged) {
      _blockPrefix = const [];
      if (cachedLayout?.pages != null) {
        _pages = cachedLayout!.pages!;
      } else {
        _pages = NovelPaginator.paginate(
          blocks: _blocks,
          width: width,
          pageHeight: pageHeight - 4,
          normalStyle: base,
          chapterStyle: chapterStyle,
          jumpStyle: jumpStyle,
          paragraphSpacing: _settings.paragraphSpacing,
          imageHeight: imageHeight,
          spacerHeight: _spacerHeight(),
        );
        _ReaderLayoutCache.put(
          cacheKey,
          _ReaderLayoutCacheEntry(pages: _pages),
        );
      }
      if (_pageController == null) {
        final target = _pendingProgress != null
            ? _pageForProgress(_pendingProgress!)
            : (_progress > 0.0001 ? _pageForProgress(_progress) : 0);
        _currentPage = target;
        _pageController = PageController(initialPage: target);
      }
      _currentPage = _currentPage.clamp(0, _pages.length);
      if (_pendingProgress == null && _pages.isNotEmpty) {
        _currentBlockIndex = _currentPage == 0
            ? 0
            : _pages[_currentPage - 1].startBlockIndex;
        _progress = _progressForPage(_currentPage);
      }
      _scheduleProgressUiUpdate();
    } else {
      if (cachedLayout?.heights != null && cachedLayout?.prefix != null) {
        _blockHeights = cachedLayout!.heights!;
        _blockPrefix = cachedLayout.prefix!;
      } else {
        _blockHeights = NovelPaginator.measureVerticalHeights(
          blocks: _blocks,
          width: width,
          normalStyle: base,
          chapterStyle: chapterStyle,
          jumpStyle: jumpStyle,
          paragraphSpacing: _settings.paragraphSpacing,
          imageHeight: imageHeight,
          spacerHeight: _spacerHeight(),
        );
        _rebuildBlockPrefix();
        _ReaderLayoutCache.put(
          cacheKey,
          _ReaderLayoutCacheEntry(heights: _blockHeights, prefix: _blockPrefix),
        );
      }
      _scrollController ??= ScrollController()..addListener(_onScroll);
      if (_pendingProgress == null) {
        _currentBlockIndex = 0;
        _progress = 0;
      }
      _scheduleProgressUiUpdate();
    }
  }

  void _scheduleProgressUiUpdate() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _progressNotifier.value = _progress;
      _labelNotifier.value = _progressLabel();
      _updatePageNotifier();
    });
  }

  void _rebuildBlockPrefix() {
    final n = _blockHeights.length;
    final prefix = List<double>.filled(n + 1, 0);
    var sum = 0.0;
    for (var i = 0; i < n; i++) {
      sum += _blockHeights[i];
      prefix[i + 1] = sum;
    }
    _blockPrefix = prefix;
  }

  double _totalBlockHeight() {
    if (_blockPrefix.isNotEmpty) return _blockPrefix.last;
    var total = 0.0;
    for (final h in _blockHeights) {
      total += h;
    }
    return total;
  }

  double _cumulativeBefore(int blockIndex) {
    if (_blockPrefix.isNotEmpty) {
      final index = blockIndex.clamp(0, _blockHeights.length);
      return _blockPrefix[index];
    }
    var total = 0.0;
    for (var i = 0; i < blockIndex && i < _blockHeights.length; i++) {
      total += _blockHeights[i];
    }
    return total;
  }

  /// 用前缀和 + 二分查找定位滚动位置所在段落。
  int _blockIndexForOffset(double bodyOffset) {
    final n = _blockHeights.length;
    if (n <= 1) return 0;
    final prefix = _blockPrefix.length == n + 1
        ? _blockPrefix
        : (() {
            final p = List<double>.filled(n + 1, 0);
            var sum = 0.0;
            for (var i = 0; i < n; i++) {
              sum += _blockHeights[i];
              p[i + 1] = sum;
            }
            return p;
          })();
    var lo = 0;
    var hi = n - 1;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (bodyOffset < prefix[mid + 1]) {
        hi = mid;
      } else {
        lo = mid + 1;
      }
    }
    return lo;
  }

  // View page 0 is the intro/header page; view pages 1.._pages.length map
  // to content pages 0.._pages.length-1.
  int _pageForProgress(double progress) {
    if (_pages.isEmpty) return 0;
    if (progress <= 0.0001) return 0;
    if (_pages.length <= 1) return 1;
    if (progress >= 0.999) return _pages.length;
    final targetBlock = NovelPaginator.blockIndexForProgress(
      progress,
      _blocks.length,
    );
    for (var i = 0; i < _pages.length; i++) {
      if (_pages[i].endBlockIndex >= targetBlock) return i + 1;
    }
    return _pages.length;
  }

  double _progressForPage(int pageIndex) {
    if (pageIndex <= 0) return 0.0;
    if (_pages.isEmpty) return 0.0;
    final contentIndex = pageIndex - 1;
    if (contentIndex >= _pages.length - 1) return 1.0;
    if (_blocks.isEmpty) return 1.0;
    return (_pages[contentIndex].startBlockIndex / _blocks.length).clamp(
      0.0,
      1.0,
    );
  }

  void _onScroll() {
    _updateProgressFromScroll();
  }

  void _updateProgressFromScroll({bool force = false}) {
    final c = _scrollController;
    if (c == null || !c.hasClients || _blocks.isEmpty) return;
    final total = _totalBlockHeight();
    if (total <= 0) return;
    final bodyOffset = (c.offset - _headerHeight).clamp(0.0, total);
    final index = _blockIndexForOffset(bodyOffset);
    final acc = _cumulativeBefore(index);
    final h = _blockHeights[index];
    final fraction = h > 0 ? ((bodyOffset - acc) / h).clamp(0.0, 1.0) : 0.0;
    final p = ((index + fraction) / _blocks.length).clamp(0.0, 1.0);
    final blockChanged = index != _currentBlockIndex;
    _progress = p.clamp(0.0, 1.0);
    _currentBlockIndex = index;
    final now = DateTime.now();
    if (force ||
        blockChanged ||
        now.difference(_lastScrollUiAt) >= _scrollUiInterval) {
      _lastScrollUiAt = now;
      _notifyProgressUi();
    }
    if (force || blockChanged) _schedulePreload();
    _scheduleSave();
  }

  void _notifyProgressUi() {
    _progressNotifier.value = _progress;
    _labelNotifier.value = _progressLabel();
    _updatePageNotifier();
  }

  void _setProgress(double p, {int? blockIndex}) {
    _progress = p.clamp(0.0, 1.0);
    if (blockIndex != null) _currentBlockIndex = blockIndex;
    _notifyProgressUi();
  }

  void _onPageChanged(int index) {
    final changed = index.clamp(0, _pages.length) != _currentPage;
    _currentPage = index.clamp(0, _pages.length);
    if (changed && !_searchJumping) {
      _clearSearchHighlight();
    }
    if (_currentPage == 0) {
      _setProgress(0, blockIndex: 0);
    } else {
      final contentIndex = (_currentPage - 1).clamp(0, _pages.length - 1);
      final startBlock = _pages[contentIndex].startBlockIndex;
      _setProgress(_progressForPage(_currentPage), blockIndex: startBlock);
    }
    _schedulePreload();
    _scheduleSave();
  }

  void _schedulePreload() {
    if (!_settingsLoaded || _blocks.isEmpty || _preloadScheduled) return;
    _preloadScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _preloadScheduled = false;
      if (!mounted) return;
      _preloadNearbyImages();
    });
  }

  void _preloadNearbyImages() {
    if (_blocks.isEmpty) return;
    final anchor = _settings.paged
        ? 'p:${_pages.length}:$_currentPage:$_layoutKey'
        : 's:${_blocks.length}:$_currentBlockIndex:$_layoutKey';
    if (anchor == _preloadAnchor) return;
    _preloadAnchor = anchor;
    final dpr = MediaQuery.maybeOf(context)?.devicePixelRatio ?? 1.0;
    final cover = _novelState.novel?.imageUrls.medium;
    if (cover != null && cover.isNotEmpty && _preloadedImageUrls.add(cover)) {
      // 与简介页 116x162 的封面使用同样的解码宽度，避免重复缓存。
      precacheImage(
        PixivProvider.url(
          cover,
          preUrl: cover,
          cacheWidth: ImageDecodeSize.extent(116, dpr),
        ),
        context,
      ).catchError((_) {});
    }
    final urls = <String>{};
    if (_settings.paged && _pages.isNotEmpty) {
      final current = _currentPage.clamp(0, _pages.length);
      final from = math.max(1, current - 1);
      final to = math.min(_pages.length, current + 2);
      for (var view = from; view <= to; view++) {
        for (final chunk in _pages[view - 1].chunks) {
          final url = chunk.imageUrl;
          if (url != null && url.isNotEmpty) urls.add(url);
        }
      }
    } else if (!_settings.paged) {
      final from = math.max(0, _currentBlockIndex - 1);
      final to = math.min(_blocks.length - 1, _currentBlockIndex + 5);
      for (var i = from; i <= to; i++) {
        final block = _blocks[i];
        final url = block.imageUrl;
        if (block.type == ReaderBlockType.image &&
            url != null &&
            url.isNotEmpty) {
          urls.add(url);
        }
      }
    }
    // 正文插图按高度解码（宽度为 infinity，只能用高度约束），和 PixivImage 对齐。
    final imageCacheHeight = ImageDecodeSize.extent(
      _imageHeightFor(_lastViewportHeight),
      dpr,
    );
    for (final url in urls) {
      if (!_preloadedImageUrls.add(url)) continue;
      precacheImage(
        PixivProvider.url(url, preUrl: url, cacheHeight: imageCacheHeight),
        context,
      ).catchError((_) {});
    }
  }

  Duration get _pageTurnDuration {
    switch (_settings.pageAnimation) {
      case NovelPageAnimation.slide:
        return const Duration(milliseconds: 260);
      case NovelPageAnimation.fade:
        return const Duration(milliseconds: 300);
      case NovelPageAnimation.none:
        return Duration.zero;
    }
  }

  void _nextPage() {
    if (_pageController == null || !_pageController!.hasClients) return;
    if (_currentPage >= _pages.length) return;
    _clearSearchHighlight();
    if (_settings.pageAnimation == NovelPageAnimation.none) {
      _pageController!.jumpToPage(_currentPage + 1);
      return;
    }
    _pageController!.nextPage(
      duration: _pageTurnDuration,
      curve: Curves.easeOutCubic,
    );
  }

  void _prevPage() {
    if (_pageController == null || !_pageController!.hasClients) return;
    if (_currentPage <= 0) return;
    _clearSearchHighlight();
    if (_settings.pageAnimation == NovelPageAnimation.none) {
      _pageController!.jumpToPage(_currentPage - 1);
      return;
    }
    _pageController!.previousPage(
      duration: _pageTurnDuration,
      curve: Curves.easeOutCubic,
    );
  }

  void _scheduleSave() {
    if (_saveTimer?.isActive ?? false) return;
    _saveTimer = Timer(const Duration(milliseconds: 450), () {
      _saveTimer = null;
      _saveProgressNow();
    });
  }

  void _saveProgressNow() {
    if (_novelState.novelTextResponse == null) return;
    _novelStore.bookPosition(_progress);
  }

  void _jumpToProgress(double p) {
    final target = p.clamp(0.0, 1.0);
    _pendingProgress = target;
    if (_settings.paged) {
      if (_pageController?.hasClients == true) {
        final page = _pageForProgress(target);
        _pageController!.jumpToPage(page);
        _onPageChanged(page);
        _pendingProgress = null;
      } else {
        if (_pageController != null) {
          _pageController!.dispose();
          _pageController = null;
        }
        setState(() {});
      }
    } else {
      _scheduleRestore();
    }
  }

  void _clearSearchHighlight() {
    if (_searchBlockIndex == null) return;
    if (!mounted) return;
    setState(() {
      _searchBlockIndex = null;
      _searchStart = null;
      _searchEnd = null;
    });
  }

  Future<void> _openSearch(BuildContext context) async {
    if (_blocks.isEmpty) {
      BotToast.showText(text: '正文还没有加载完成');
      return;
    }
    final result = await Navigator.of(context).push<NovelSearchResult>(
      MaterialPageRoute(
        builder: (_) => NovelSearchPage(
          title: _novelState.novel?.title ?? '',
          blocks: _blocks,
        ),
      ),
    );
    if (!mounted || result == null) return;
    _jumpToSearchHit(result);
  }

  void _jumpToSearchHit(NovelSearchResult result) {
    if (_blocks.isEmpty) return;
    final target = result.blockIndex.clamp(0, _blocks.length - 1);
    final block = _blocks[target];
    final start = result.start.clamp(0, block.text.length);
    final end = result.end.clamp(start, block.text.length);
    setState(() {
      _searchBlockIndex = target;
      _searchStart = start;
      _searchEnd = end;
    });
    if (_settings.paged && _pageController?.hasClients == true) {
      var targetPage = _pages.length;
      var found = false;
      for (var i = 0; i < _pages.length && !found; i++) {
        for (final chunk in _pages[i].chunks) {
          if (chunk.blockIndex != target) continue;
          final chunkStart = chunk.startOffset;
          final chunkEnd = chunkStart + chunk.text.length;
          if (start >= chunkStart && start < chunkEnd) {
            targetPage = i + 1;
            found = true;
            break;
          }
        }
      }
      if (!found) {
        for (var i = 0; i < _pages.length; i++) {
          if (_pages[i].endBlockIndex >= target) {
            targetPage = i + 1;
            break;
          }
        }
      }
      _searchJumping = true;
      _pageController!.jumpToPage(targetPage);
      _onPageChanged(targetPage);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _searchJumping = false;
      });
      return;
    }
    final c = _scrollController;
    if (!_settings.paged &&
        c != null &&
        c.hasClients &&
        _blockHeights.length == _blocks.length) {
      final headerBox =
          _headerKey.currentContext?.findRenderObject() as RenderBox?;
      if (headerBox != null) _headerHeight = headerBox.size.height;
      final frac = block.text.isEmpty ? 0.0 : start / block.text.length;
      final offset =
          _headerHeight +
          _cumulativeBefore(target) +
          _blockHeights[target] * frac -
          96;
      c.jumpTo(offset.clamp(0.0, c.position.maxScrollExtent));
      _updateProgressFromScroll(force: true);
      _scheduleSave();
      return;
    }
    _jumpToProgress(NovelPaginator.progressForBlock(target, _blocks.length));
  }

  void _scheduleRestore() {
    if (_restoreScheduled) return;
    _restoreScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _restoreScheduled = false;
      _restorePending();
    });
  }

  void _restorePending() {
    if (!mounted) return;
    final pending = _pendingProgress;
    if (pending == null) return;
    if (_settings.paged) {
      if (_pageController == null || _pages.isEmpty) return;
      if (_pageController!.hasClients) {
        final target = _pageForProgress(pending);
        final current = _pageController!.page?.round();
        if (current != target) _pageController!.jumpToPage(target);
        _onPageChanged(target);
        _pendingProgress = null;
      }
    } else {
      final c = _scrollController;
      if (c == null || !c.hasClients || _blocks.isEmpty) return;
      final headerBox =
          _headerKey.currentContext?.findRenderObject() as RenderBox?;
      if (headerBox == null) return;
      _headerHeight = headerBox.size.height;
      final targetBlock = NovelPaginator.blockIndexForProgress(
        pending,
        _blocks.length,
      );
      final max = c.position.maxScrollExtent;
      final offset = pending >= 0.999
          ? max
          : (pending <= 0.0001
                ? 0.0
                : _headerHeight + _cumulativeBefore(targetBlock));
      c.jumpTo(offset.clamp(0.0, max));
      _pendingProgress = null;
      _updateProgressFromScroll(force: true);
    }
  }

  String _chapterLabelForBlock(int blockIndex) {
    if (_seriesChapters.isNotEmpty) {
      final idx = _seriesChapters.indexWhere((e) => e.id == widget.id);
      if (idx >= 0) return '第 ${idx + 1}/${_seriesChapters.length} 章';
    }
    final chapterBlocks = <int>[];
    for (var i = 0; i < _blocks.length; i++) {
      if (_blocks[i].type == ReaderBlockType.chapterTitle) chapterBlocks.add(i);
    }
    if (chapterBlocks.isNotEmpty) {
      var current = 0;
      for (var i = 0; i < chapterBlocks.length; i++) {
        if (chapterBlocks[i] <= blockIndex) current = i;
      }
      return '第 ${current + 1}/${chapterBlocks.length} 章';
    }
    return '';
  }

  String _progressLabel() {
    final percent = (_progress * 100).round().clamp(0, 100).toInt();
    final blockIdx = _currentBlockIndex
        .clamp(0, math.max(0, _blocks.length - 1))
        .toInt();
    final chapter = _chapterLabelForBlock(blockIdx);
    if (_settings.paged) {
      final totalPages = _pages.length + 1;
      final pageText = _currentPage == 0
          ? '简介 · 第 1/$totalPages 页'
          : '第 ${_currentPage + 1}/$totalPages 页';
      return chapter.isEmpty
          ? '$percent% · $pageText'
          : '$percent% · $pageText · $chapter';
    }
    return chapter.isEmpty ? '$percent%' : '$percent% · $chapter';
  }

  _ChapterTarget? _prevTarget() {
    if (_seriesChapters.isNotEmpty) {
      final idx = _seriesChapters.indexWhere((e) => e.id == widget.id);
      if (idx > 0) {
        final n = _seriesChapters[idx - 1];
        return _ChapterTarget(id: n.id, title: n.title, novel: n);
      }
    }
    final nav = _novelState.novelTextResponse?.seriesNavigation?.prevNovel;
    if (nav != null && nav.viewable) {
      return _ChapterTarget(id: nav.id, title: nav.title ?? '上一章');
    }
    return null;
  }

  _ChapterTarget? _nextTarget() {
    if (_seriesChapters.isNotEmpty) {
      final idx = _seriesChapters.indexWhere((e) => e.id == widget.id);
      if (idx >= 0 && idx + 1 < _seriesChapters.length) {
        final n = _seriesChapters[idx + 1];
        return _ChapterTarget(id: n.id, title: n.title, novel: n);
      }
    }
    final nav = _novelState.novelTextResponse?.seriesNavigation?.nextNovel;
    if (nav != null && nav.viewable) {
      return _ChapterTarget(id: nav.id, title: nav.title ?? '下一章');
    }
    return null;
  }

  void _openTarget(_ChapterTarget target) {
    Navigator.of(context, rootNavigator: true).pushReplacement(
      MaterialPageRoute(
        builder: (_) => NovelViewerPage(id: target.id, novel: target.novel),
      ),
    );
  }

  Future<void> _toggleNovelBookmark() async {
    final novel = _novelState.novel;
    if (novel == null) return;
    try {
      if (!novel.isBookmarked) {
        await apiClient.postNovelBookmarkAdd(
          novel.id,
          ref.read(userSettingProvider).defaultPrivateLike
              ? 'private'
              : 'public',
        );
        HapticUtil.medium();
        if (mounted) {
          setState(() => novel.isBookmarked = true);
          novelBookmarkRevision.value++;
          BotToast.showText(text: '已收藏');
        }
      } else {
        await apiClient.postNovelBookmarkDelete(novel.id);
        HapticUtil.light();
        if (mounted) {
          setState(() => novel.isBookmarked = false);
          novelBookmarkRevision.value++;
          BotToast.showText(text: '已取消收藏');
        }
      }
    } catch (e) {
      if (mounted) BotToast.showText(text: '收藏操作失败，请检查登录状态或网络');
    }
  }
}
