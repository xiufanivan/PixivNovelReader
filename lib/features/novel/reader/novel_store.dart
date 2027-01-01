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

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:html/parser.dart';
import 'package:dio/dio.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:pixez/core/services/lprinter.dart';
import 'package:pixez/data/models/novel_recom_response.dart';
import 'package:pixez/data/models/novel_viewer_persist.dart';
import 'package:pixez/data/models/novel_web_response.dart';
import 'package:pixez/data/network/api_client.dart';
import 'package:pixez/features/novel/history/novel_history_store.dart';
import 'package:pixez/features/novel/reader/image_text.dart';
import 'package:pixez/features/novel/reader/novel_content_cache.dart';
import 'package:pixez/features/novel/reader/novel_progress_revision.dart';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'novel_store.freezed.dart';
part 'novel_store.g.dart';

@freezed
abstract class NovelState with _$NovelState {
  const factory NovelState({
    Novel? novel,
    NovelWebResponse? novelTextResponse,
    String? errorMessage,
    @Default(false) bool positionBooked,
    @Default(0.0) double bookedOffset,
    @Default([]) List<NovelSpansData> spans,
  }) = _NovelState;
}

@riverpod
class NovelStore extends _$NovelStore {
  final NovelViewerPersistProvider _novelViewerPersistProvider =
      NovelViewerPersistProvider();

  @override
  NovelState build(int id, Novel? novel) {
    return NovelState(novel: novel);
  }

  Future<void> bookPosition(double offset) async {
    LPrinter.d("bookPosition $offset");
    await _novelViewerPersistProvider.open();
    await _novelViewerPersistProvider.insert(
      NovelViewerPersist(novelId: id, offset: offset),
    );
    notifyNovelProgressChanged();
    // 进度已经落库并通知书架刷新；这里不再更新 state，避免每次保存进度
    // 都让正在阅读的页面整页重建。首次进入时 fetchOffset() 会写入恢复位置。
  }

  Future<void> deleteBookPosition() async {
    LPrinter.d("deleteBookPosition");
    await _novelViewerPersistProvider.open();
    await _novelViewerPersistProvider.delete(id);
    notifyNovelProgressChanged();
    if (!ref.mounted) return;
    state = state.copyWith(positionBooked: false);
  }

  Future<void> fetch() async {
    state = state.copyWith(
      errorMessage: null,
      positionBooked: false,
      bookedOffset: 0.0,
    );
    // 必须先读出上次阅读位置，再放出正文，这样阅读页第一次构建就能恢复进度。
    await fetchOffset();
    if (!ref.mounted) return;
    final cached = NovelContentCache.get(id);
    if (cached != null && (state.novel != null || cached.novel != null)) {
      state = state.copyWith(
        novelTextResponse: cached.response,
        spans: cached.spans,
        novel: state.novel ?? cached.novel,
        errorMessage: null,
      );
      final novel = state.novel;
      if (novel != null) {
        ref.read(novelHistoryStoreProvider.notifier).insert(novel);
      }
      return;
    }
    try {
      final response = await apiClient.webviewNovel(id);
      if (!ref.mounted) return;
      final parsed = await compute<String, _NovelFetchParsed>(
        _parseNovelContent,
        response.data as String,
      );
      final novelTextResponse = parsed.response;
      final spans = parsed.spans;
      if (!ref.mounted) return;
      state = state.copyWith(
        novelTextResponse: novelTextResponse,
        spans: spans,
      );
      if (state.novel == null) {
        Response detailResponse = await apiClient.getNovelDetail(id);
        if (!ref.mounted) return;
        state = state.copyWith(
          novel: Novel.fromJson(detailResponse.data['novel']),
        );
      }
      final novel = state.novel!;
      NovelContentCache.put(
        id,
        response: novelTextResponse,
        spans: spans,
        novel: novel,
      );
      ref.read(novelHistoryStoreProvider.notifier).insert(novel);
    } catch (e) {
      if (!ref.mounted) return;
      LPrinter.d(e);
      state = state.copyWith(errorMessage: e.toString());
    }
  }

  Future<void> fetchOffset() async {
    try {
      await _novelViewerPersistProvider.open();
      final result = await _novelViewerPersistProvider.getNovelPersistById(id);
      if (!ref.mounted) return;
      if (result != null) {
        LPrinter.d("fetchOffset ${result.offset}");
        state = state.copyWith(
          positionBooked: true,
          bookedOffset: result.offset,
        );
      }
    } catch (e) {}
  }
}

class ComputeSpan {
  final BuildContext context;
  final NovelWebResponse webResponse;

  ComputeSpan(this.context, this.webResponse);
}

class _NovelFetchParsed {
  final NovelWebResponse response;
  final List<NovelSpansData> spans;

  const _NovelFetchParsed({required this.response, required this.spans});
}

/// 在后台 Isolate 中完成 HTML 解析、JSON 反序列化和正文 spans 构建。
_NovelFetchParsed _parseNovelContent(String html) {
  final json = parseNovelJsonFromHtml(html);
  if (json == null) {
    throw const FormatException('Unable to parse novel data from Pixiv HTML');
  }
  final response = NovelWebResponse.fromJson(
    Map<String, dynamic>.from(jsonDecode(json) as Map),
  );
  return _NovelFetchParsed(response: response, spans: buildSpans(response));
}

List<NovelSpansData> buildSpans(NovelWebResponse webResponse) {
  final novelSpansGenerator = NovelSpansGenerator();
  return novelSpansGenerator.buildSpans(webResponse);
}

String? parseNovelJsonFromHtml(String html) {
  final document = parse(html);
  for (final scriptElement in document.querySelectorAll('script')) {
    final scriptContent = scriptElement.innerHtml;
    final novelIndex = scriptContent.indexOf('novel:');
    if (novelIndex == -1) {
      continue;
    }
    final objectStart = scriptContent.indexOf('{', novelIndex);
    if (objectStart == -1) {
      continue;
    }
    return _readBalancedJsonObject(scriptContent, objectStart);
  }
  return null;
}

String? _readBalancedJsonObject(String source, int start) {
  var depth = 0;
  var inString = false;
  var escaped = false;

  for (var i = start; i < source.length; i++) {
    final char = source[i];
    if (inString) {
      if (escaped) {
        escaped = false;
      } else if (char == '\\') {
        escaped = true;
      } else if (char == '"') {
        inString = false;
      }
      continue;
    }

    if (char == '"') {
      inString = true;
    } else if (char == '{') {
      depth++;
    } else if (char == '}') {
      depth--;
      if (depth == 0) {
        return source.substring(start, i + 1);
      }
    }
  }
  return null;
}
