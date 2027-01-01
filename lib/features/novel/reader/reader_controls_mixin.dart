part of 'novel_viewer.dart';

mixin _ReaderControlsMixin on _ReaderPagingMixin {
  Future<void> initMethod() async {
    if (!Platform.isAndroid) return;
    bool results = await SupportorPlugin.processText();
    if (mounted) {
      setState(() {
        supportTranslate = results;
      });
    }
  }

  Future<void> _handleScreenCall(MethodCall call) async {
    if (!mounted || !_routeActive) return;
    if (!_settings.volumeKeyTurn) return;
    if (call.method == 'volumeUp') {
      _turnPageByVolume(previous: true);
    } else if (call.method == 'volumeDown') {
      _turnPageByVolume(previous: false);
    }
  }

  void _turnPageByVolume({required bool previous}) {
    if (!mounted || _settingsSheetOpen) return;
    if (_settings.paged) {
      if (previous) {
        _prevPage();
      } else {
        _nextPage();
      }
      return;
    }
    final c = _scrollController;
    if (c == null || !c.hasClients) return;
    final pageHeight = math.max(
      120.0,
      _lastViewportHeight -
          _pageTopInset(_stableTop) -
          _pageBottomInset(_stableBottom),
    );
    final target = (c.offset + (previous ? -pageHeight : pageHeight)).clamp(
      0.0,
      c.position.maxScrollExtent,
    );
    if (_settings.pageAnimation == NovelPageAnimation.none) {
      c.jumpTo(target);
    } else {
      c.animateTo(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _syncVolumeKeys() async {
    if (!Platform.isAndroid) return;
    final enabled =
        mounted &&
        _settingsLoaded &&
        _settings.volumeKeyTurn &&
        _routeActive &&
        !_settingsSheetOpen;
    try {
      await _readerScreenChannel.invokeMethod('setVolumeKeyPageTurn', enabled);
    } catch (_) {}
  }

  void _startInfoTicker() {
    _refreshInfoTicker();
    _infoTicker?.cancel();
    _infoTicker = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _refreshInfoTicker(),
    );
  }

  void _refreshInfoTicker() {
    final now = DateTime.now();
    _clockNotifier.value =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    _refreshBattery();
  }

  Future<void> _refreshBattery() async {
    if (!Platform.isAndroid) return;
    try {
      final level = await _readerScreenChannel.invokeMethod<int>(
        'getBatteryLevel',
      );
      if (level != null && mounted) {
        _batteryNotifier.value = '${level.clamp(0, 100)}%';
      }
    } catch (_) {}
  }

  Future<void> _loadReaderPrefs() async {
    final fallback = ref.read(userSettingProvider).novelFontsize;
    final loaded = await NovelReaderPrefs.load(fallbackFontSize: fallback);
    if (!mounted) return;
    setState(() {
      _settings = loaded;
      _settingsLoaded = true;
    });
    _chromeVisibleNotifier.value = false;
    _applyKeepScreenOn();
    _applySystemUi();
    _applyBrightness();
    _syncAutoScroll();
    _syncVolumeKeys();
  }

  Future<void> _applyBrightness() async {
    if (!Platform.isAndroid) return;
    final value = _settings.followSystemBrightness
        ? -1.0
        : _settings.brightness.clamp(0.1, 1.0);
    try {
      await _readerScreenChannel.invokeMethod('setWindowBrightness', value);
    } catch (_) {}
  }

  Future<void> _applyKeepScreenOn() async {
    if (!Platform.isAndroid) return;
    try {
      await _readerScreenChannel.invokeMethod(
        'keepScreenOn',
        _settings.keepScreenOn && mounted,
      );
    } catch (_) {}
  }

  void _applySystemUi() {
    if (!Platform.isAndroid) return;
    final palette = _currentPalette;
    final dark = palette.brightness == Brightness.dark;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: palette.background,
        systemNavigationBarIconBrightness: dark
            ? Brightness.light
            : Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
    );
  }

  void _setChromeVisible(bool visible) {
    if (!mounted || _chromeVisibleNotifier.value == visible) return;
    _chromeVisibleNotifier.value = visible;
  }

  void _toggleChrome() {
    _setChromeVisible(!_chromeVisibleNotifier.value);
  }

  void _syncAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = null;
    if (!mounted || !_settings.autoScroll || !_appActive || !_routeActive) {
      return;
    }
    if (_settings.paged) {
      final seconds = (12.0 - _settings.autoScrollSpeed * 1.8).clamp(3.0, 12.0);
      _autoScrollTimer = Timer.periodic(
        Duration(milliseconds: (seconds * 1000).round()),
        (_) {
          if (!mounted ||
              !_settings.autoScroll ||
              !_appActive ||
              !_routeActive) {
            return;
          }
          if (_pages.isNotEmpty && _currentPage < _pages.length) {
            _nextPage();
          } else {
            _autoScrollTimer?.cancel();
            _autoScrollTimer = null;
          }
        },
      );
    } else {
      _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
        if (!mounted || !_settings.autoScroll || !_appActive || !_routeActive) {
          return;
        }
        final c = _scrollController;
        if (c == null || !c.hasClients) return;
        final max = c.position.maxScrollExtent;
        if (c.offset >= max - 0.5) {
          _autoScrollTimer?.cancel();
          _autoScrollTimer = null;
          return;
        }
        final step = _settings.autoScrollSpeed * 0.6;
        c.jumpTo(math.min(max, c.offset + step));
      });
    }
  }
}
