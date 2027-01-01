/*
 * Copyright (C) 2020. by perol_notsf, All rights reserved
 *
 * This program is free software: you can redistribute it and/or modify it under
 * the terms of the GNU General Public License as published by the Free Software
 * Foundation, either version 3 of the License, or (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful, but WITHOUT ANY
 * WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
 * FOR A PARTICULAR PURPOSE.  See the GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License along with
 * this program. If not, see <http://www.gnu.org/licenses/>.
 *
 */

import 'package:pixez/core/services/lprinter.dart';
import 'package:dio/dio.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:pixez/core/types.dart';
import 'package:pixez/data/models/novel_recom_response.dart';
import 'package:pixez/data/network/api_client.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'novel_lighting_store.freezed.dart';
part 'novel_lighting_store.g.dart';

@freezed
abstract class NovelLightingState with _$NovelLightingState {
  const factory NovelLightingState({
    @Default([]) List<Novel> novels,
    String? errorMessage,
  }) = _NovelLightingState;
}

@riverpod
class NovelLightingStore extends _$NovelLightingStore {
  static final Map<String, NovelLightingState> _shelfCache = {};
  static final Map<String, DateTime> _cacheTime = {};
  static const Duration _rankCacheTtl = Duration(minutes: 5);

  FutureGet? _source;
  EasyRefreshController? controller;
  String? nextUrl;
  bool _hasBound = false;
  Future<void>? _activeFetch;
  Future<void>? _activeNext;

  static bool _isShelfTag(String tag) => tag.startsWith('shelf_');

  static bool _isRankTag(String tag) => tag.startsWith('rank_');

  static void clearShelfCache() {
    _shelfCache.clear();
    _cacheTime.clear();
  }

  @override
  NovelLightingState build(String tag) {
    if (_isShelfTag(tag)) {
      final cached = _shelfCache[tag];
      if (cached != null) {
        _hasBound = true;
        return cached;
      }
    } else if (_isRankTag(tag)) {
      final cached = _shelfCache[tag];
      final savedAt = _cacheTime[tag];
      if (cached != null &&
          savedAt != null &&
          DateTime.now().difference(savedAt) <= _rankCacheTtl) {
        _hasBound = true;
        return cached;
      }
    }
    return const NovelLightingState();
  }

  void _cacheState() {
    if (_isShelfTag(tag) || _isRankTag(tag)) {
      _shelfCache[tag] = state;
      _cacheTime[tag] = DateTime.now();
    }
  }

  /// [reuseExisting] 用于书架预取：若同一 tag 已经在加载或已加载过，
  /// 页面首次挂载时直接复用，不再重复发请求。
  Future<void> bind(
    FutureGet source, {
    EasyRefreshController? controller,
    bool reuseExisting = false,
  }) {
    _source = source;
    this.controller = controller;
    if (reuseExisting && _hasBound) {
      return _activeFetch ?? Future<void>.value();
    }
    _hasBound = true;
    return fetch();
  }

  Future<void> fetch() {
    final future = _fetchInternal();
    _activeFetch = future;
    return future.whenComplete(() {
      if (identical(_activeFetch, future)) _activeFetch = null;
    });
  }

  Future<void> _fetchInternal() async {
    final source = _source;
    if (source == null) return;
    nextUrl = null;
    state = state.copyWith(errorMessage: null);
    try {
      Response response = await source();
      if (!ref.mounted) return;
      NovelRecomResponse novelRecomResponse = NovelRecomResponse.fromJson(
        response.data,
      );
      nextUrl = novelRecomResponse.nextUrl;
      final novel = novelRecomResponse.novels;
      state = state.copyWith(novels: [...novel], errorMessage: null);
      _cacheState();
      controller?.finishRefresh(IndicatorResult.success);
    } catch (e) {
      if (!ref.mounted) return;
      LPrinter.d(e);
      state = state.copyWith(errorMessage: e.toString());
      controller?.finishRefresh(IndicatorResult.fail);
    }
  }

  Future<void> next() {
    final active = _activeNext;
    if (active != null) return active;
    final future = _nextInternal();
    _activeNext = future;
    return future.whenComplete(() {
      if (identical(_activeNext, future)) _activeNext = null;
    });
  }

  Future<void> _nextInternal() async {
    if (nextUrl != null && nextUrl!.isNotEmpty) {
      try {
        Response response = await apiClient.getNext(nextUrl!);
        if (!ref.mounted) return;
        NovelRecomResponse novelRecomResponse = NovelRecomResponse.fromJson(
          response.data,
        );
        nextUrl = novelRecomResponse.nextUrl;
        final novel = novelRecomResponse.novels;
        state = state.copyWith(novels: [...state.novels, ...novel]);
        _cacheState();
        controller?.finishLoad(IndicatorResult.success);
      } catch (e) {
        if (!ref.mounted) return;
        controller?.finishLoad(IndicatorResult.fail);
      }
    } else {
      controller?.finishLoad(IndicatorResult.noMore);
    }
  }
}
