import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dio_compatibility_layer/dio_compatibility_layer.dart';
import 'package:pixez/app/app_container.dart';
import 'package:pixez/core/services/hoster.dart';
import 'package:pixez/core/services/pixiv_image_source.dart';
import 'package:pixez/data/models/novel_recom_response.dart';
import 'package:pixez/data/models/novel_series_detail.dart';
import 'package:pixez/data/models/novel_web_response.dart';
import 'package:pixez/data/network/api_client.dart';
import 'package:pixez/data/network/pixez_network_settings.dart';
import 'package:pixez/features/novel/download/novel_download_epub.dart';
import 'package:pixez/features/novel/download/novel_download_export.dart';
import 'package:pixez/features/novel/download/novel_download_models.dart';
import 'package:pixez/features/novel/download/novel_download_text.dart';
import 'package:pixez/features/novel/reader/novel_store.dart';
import 'package:pixez/data/stores/user_setting.dart';
import 'package:rhttp/rhttp.dart' as r;

enum NovelDownloadFormat { txt, epub }

class NovelDownloadProgress {
  final String label;
  final double fraction;

  const NovelDownloadProgress(this.label, this.fraction);
}

class NovelDownloadException implements Exception {
  final String message;
  const NovelDownloadException(this.message);

  @override
  String toString() => message;
}

class NovelDownloadCancelled implements Exception {
  const NovelDownloadCancelled();

  @override
  String toString() => '已取消下载';
}

/// 下载任务的取消令牌，同时用于中断 Dio 请求和章节/插图循环。
class NovelDownloadCancelToken {
  final CancelToken _dioToken = CancelToken();

  bool get isCancelled => _dioToken.isCancelled;

  CancelToken get dioToken => _dioToken;

  void cancel() {
    if (!_dioToken.isCancelled) {
      _dioToken.cancel('download cancelled');
    }
  }

  void throwIfCancelled() {
    if (isCancelled) throw const NovelDownloadCancelled();
  }
}

/// 以有限并发执行 [count] 个任务，并按原始下标顺序返回结果。
Future<List<T>> runOrderedConcurrentPool<T>(
  int count,
  int concurrency,
  Future<T> Function(int index) task,
) async {
  if (count <= 0) return <T>[];
  final results = List<T?>.filled(count, null);
  var nextIndex = 0;
  Future<void> worker() async {
    while (true) {
      if (nextIndex >= count) return;
      final index = nextIndex++;
      results[index] = await task(index);
    }
  }

  final workers = math.min(math.max(1, concurrency), count);
  await Future.wait(List.generate(workers, (_) => worker()));
  return List<T>.generate(count, (i) => results[i] as T, growable: false);
}

class NovelDownloadService {
  NovelDownloadService({
    ApiClient? api,
    this.maxChapterAttempts = 3,
    this.chapterConcurrency = 2,
    this.imageConcurrency = 3,
    this.retryDelay = const Duration(milliseconds: 500),
  }) : api = api ?? apiClient,
       assert(maxChapterAttempts > 0),
       assert(chapterConcurrency > 0),
       assert(imageConcurrency > 0);

  final ApiClient api;
  final int maxChapterAttempts;
  final int chapterConcurrency;
  final int imageConcurrency;
  final Duration retryDelay;
  Dio? _imageDio;

  Future<Response> _apiCall(
    Future<Response> Function(CancelToken? cancelToken) request,
    NovelDownloadCancelToken? cancelToken,
  ) async {
    cancelToken?.throwIfCancelled();
    try {
      return await request(cancelToken?.dioToken);
    } on DioException catch (e) {
      if (cancelToken?.isCancelled == true ||
          e.type == DioExceptionType.cancel) {
        throw const NovelDownloadCancelled();
      }
      rethrow;
    }
  }

  Future<Dio> _getImageDio() async {
    if (_imageDio != null) return _imageDio!;
    final setting = appContainer.read(userSettingProvider);
    final client = await r.RhttpCompatibleClient.create(
      settings: PixezNetworkSettings.forImages(
        setting.pictureSource,
        setting.networkMode,
        proxyUrl: setting.proxyUrl,
      ),
    );
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 45),
        headers: Hoster.header(),
        validateStatus: (code) => code != null && code >= 200 && code < 300,
      ),
    );
    dio.interceptors.add(
      PixivImageSourceInterceptor(
        networkMode: () => appContainer.read(userSettingProvider).networkMode,
        pictureSource: () =>
            appContainer.read(userSettingProvider).pictureSource,
      ),
    );
    dio.httpClientAdapter = ConversionLayerAdapter(client);
    _imageDio = dio;
    return dio;
  }

  DownloadNovel _fromNovel(Novel novel, NovelWebResponse web) {
    final uploaded = <String, String>{};
    web.images?.forEach((key, image) {
      final best =
          image.urls.original ??
          image.urls.the1200X1200 ??
          image.urls.the480Mw ??
          image.urls.the240Mw ??
          image.urls.the128X128;
      if (best != null && best.trim().isNotEmpty) uploaded[key] = best;
    });
    final seriesId =
        web.seriesId?.toString() ?? novel.series.id?.toString() ?? '';
    final seriesTitle = web.seriesTitle?.toString() ?? novel.series.title ?? '';
    return DownloadNovel(
      id: novel.id.toString(),
      title: novel.title,
      description: novel.caption,
      content: web.text,
      userName: novel.user.name,
      userId: novel.user.id.toString(),
      coverUrl: novel.imageUrls.large.trim().isNotEmpty
          ? novel.imageUrls.large
          : web.coverUrl,
      tags: novel.tags
          .map((e) => e.name)
          .where((e) => e.trim().isNotEmpty)
          .toList(),
      language: 'ja',
      characterCount: novel.textLength,
      createDate: novel.createDate.toIso8601String(),
      uploadDate: novel.createDate.toIso8601String(),
      seriesNavTitle: seriesTitle,
      seriesId: seriesId,
      uploadedImages: uploaded,
    );
  }

  Future<DownloadBook> fetchSingleBook(
    int novelId, {
    void Function(NovelDownloadProgress)? onProgress,
    NovelDownloadCancelToken? cancelToken,
  }) async {
    cancelToken?.throwIfCancelled();
    onProgress?.call(const NovelDownloadProgress('正在获取小说信息…', 0.08));
    final detailResp = await _apiCall(
      (token) => api.getNovelDetail(novelId, cancelToken: token),
      cancelToken,
    );
    final rawNovel = detailResp.data['novel'];
    if (rawNovel == null) {
      throw const NovelDownloadException('没有找到这篇小说');
    }
    final novel = Novel.fromJson(Map<String, dynamic>.from(rawNovel as Map));
    cancelToken?.throwIfCancelled();
    onProgress?.call(const NovelDownloadProgress('正在获取小说正文…', 0.2));
    final webResp = await _apiCall(
      (token) => api.webviewNovel(novelId, cancelToken: token),
      cancelToken,
    );
    final html = webResp.data is String
        ? webResp.data as String
        : jsonEncode(webResp.data);
    final jsonText = parseNovelJsonFromHtml(html);
    if (jsonText == null || jsonText.trim().isEmpty) {
      throw const NovelDownloadException('没有获取到小说正文（内容可能为空或已受限）');
    }
    final web = NovelWebResponse.fromJson(
      Map<String, dynamic>.from(jsonDecode(jsonText) as Map),
    );
    if (web.text.trim().isEmpty) {
      throw const NovelDownloadException('没有获取到小说正文（内容为空，可能需要登录或被限制访问）');
    }
    final dl = _fromNovel(novel, web);
    cancelToken?.throwIfCancelled();
    onProgress?.call(const NovelDownloadProgress('章节准备完成', 0.35));
    return BookFactory.buildSingleBook(dl);
  }

  Future<DownloadBook> fetchSeriesBook(
    int seriesId, {
    void Function(NovelDownloadProgress)? onProgress,
    NovelDownloadCancelToken? cancelToken,
  }) async {
    cancelToken?.throwIfCancelled();
    onProgress?.call(const NovelDownloadProgress('正在获取合集目录…', 0.03));
    final novels = <Novel>[];
    final seen = <int>{};
    NovelSeriesDetail? meta;

    void absorb(Response resp) {
      final parsed = NovelSeriesResponse.fromJson(
        Map<String, dynamic>.from(resp.data as Map),
      );
      meta ??= parsed.novelSeriesDetail;
      for (final n in parsed.novels) {
        if (seen.add(n.id)) novels.add(n);
      }
    }

    var resp = await _apiCall(
      (token) => api.novelSeries(seriesId, cancelToken: token),
      cancelToken,
    );
    absorb(resp);
    var parsedNext = NovelSeriesResponse.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    ).nextUrl;
    var guard = 0;
    while (parsedNext != null && parsedNext.trim().isNotEmpty && guard < 200) {
      cancelToken?.throwIfCancelled();
      guard++;
      onProgress?.call(
        NovelDownloadProgress('正在获取合集目录（已发现 ${novels.length} 篇）…', 0.05),
      );
      resp = await _apiCall(
        (token) => api.getNext(parsedNext!, cancelToken: token),
        cancelToken,
      );
      final parsed = NovelSeriesResponse.fromJson(
        Map<String, dynamic>.from(resp.data as Map),
      );
      for (final n in parsed.novels) {
        if (seen.add(n.id)) novels.add(n);
      }
      parsedNext = parsed.nextUrl;
    }
    if (novels.isEmpty || meta == null) {
      throw const NovelDownloadException('合集里没有可下载的小说');
    }
    final detail = meta!;
    final total = novels.length;
    var completedCount = 0;
    // 章节以最多 2 路并发获取，最终仍按目录顺序组装，避免乱序。
    final results = await runOrderedConcurrentPool<DownloadNovel?>(
      total,
      chapterConcurrency,
      (i) async {
        cancelToken?.throwIfCancelled();
        final n = novels[i];
        DownloadNovel? downloaded;
        final frac = 0.05 + 0.3 * (completedCount / total);
        for (var attempt = 1; attempt <= maxChapterAttempts; attempt++) {
          cancelToken?.throwIfCancelled();
          final retryLabel = attempt > 1 ? '（第 $attempt 次尝试）' : '';
          onProgress?.call(
            NovelDownloadProgress(
              '正在获取章节 ${i + 1}/$total$retryLabel',
              frac,
            ),
          );
          try {
            final webResp = await _apiCall(
              (token) => api.webviewNovel(n.id, cancelToken: token),
              cancelToken,
            );
            final html = webResp.data is String
                ? webResp.data as String
                : jsonEncode(webResp.data);
            final jsonText = parseNovelJsonFromHtml(html);
            if (jsonText == null || jsonText.trim().isEmpty) {
              throw const NovelDownloadException('没有获取到正文');
            }
            final web = NovelWebResponse.fromJson(
              Map<String, dynamic>.from(jsonDecode(jsonText) as Map),
            );
            if (web.text.trim().isEmpty) {
              throw const NovelDownloadException('正文为空');
            }
            downloaded = _fromNovel(n, web);
            break;
          } on NovelDownloadCancelled {
            rethrow;
          } catch (_) {
            if (attempt < maxChapterAttempts) {
              await Future<void>.delayed(retryDelay);
            }
          }
        }
        completedCount++;
        return downloaded;
      },
    );
    final dls = <DownloadNovel>[];
    final chapterNumbers = <int>[];
    final failedChapters = <String>[];
    for (var i = 0; i < total; i++) {
      final downloaded = results[i];
      if (downloaded == null) {
        failedChapters.add('第 ${i + 1} 章《${novels[i].title}》');
      } else {
        dls.add(downloaded);
        chapterNumbers.add(i + 1);
      }
    }
    cancelToken?.throwIfCancelled();
    if (dls.isEmpty) {
      throw NovelDownloadException('合集里的 $total 章都没有获取到正文，请稍后重试');
    }
    final skipped = failedChapters.isEmpty
        ? ''
        : '，跳过 ${failedChapters.length} 章';
    onProgress?.call(
      NovelDownloadProgress('已获取 ${dls.length}/$total 章$skipped', 0.35),
    );
    final first = novels.first;
    final last = novels.last;
    return BookFactory.buildSeriesBook(
      seriesId: detail.id.toString(),
      seriesTitle: detail.title,
      description: detail.caption ?? '',
      authorName: detail.user.name,
      authorId: detail.user.id.toString(),
      novels: dls,
      chapterNumbers: chapterNumbers,
      totalChapterCount: total,
      failedChapters: failedChapters,
      createdDate: first.createDate.toIso8601String(),
      updatedDate: last.createDate.toIso8601String(),
      coverUrl: first.imageUrls.large,
    );
  }

  Future<Uint8List> buildTxt(
    DownloadBook book, {
    void Function(NovelDownloadProgress)? onProgress,
    NovelDownloadCancelToken? cancelToken,
  }) async {
    cancelToken?.throwIfCancelled();
    onProgress?.call(const NovelDownloadProgress('正在生成 TXT…', 0.88));
    await Future<void>.delayed(const Duration(milliseconds: 30));
    cancelToken?.throwIfCancelled();
    final bytes = await buildTxtInBackground(book);
    cancelToken?.throwIfCancelled();
    onProgress?.call(const NovelDownloadProgress('TXT 生成完成', 1));
    return bytes;
  }

  Future<List<String>?> _fetchIllustPages(
    String id,
    Map<String, List<String>?> cache,
    NovelDownloadCancelToken? cancelToken,
  ) async {
    if (cache.containsKey(id)) return cache[id];
    cancelToken?.throwIfCancelled();
    try {
      final resp = await _apiCall(
        (token) => api.getIllustDetail(int.parse(id), cancelToken: token),
        cancelToken,
      );
      final illust = resp.data['illust'] as Map?;
      final urls = <String>[];
      final pages = illust?['meta_pages'] as List?;
      if (pages != null && pages.isNotEmpty) {
        for (final p in pages) {
          final img = (p as Map)['image_urls'] as Map?;
          final u = img?['original'] ?? img?['large'] ?? img?['medium'];
          if (u != null && u.toString().isNotEmpty) urls.add(u.toString());
        }
      }
      if (urls.isEmpty) {
        final single = illust?['meta_single_page'] as Map?;
        final img = illust?['image_urls'] as Map?;
        final u =
            single?['original_image_url'] ??
            img?['original'] ??
            img?['large'] ??
            img?['medium'];
        if (u != null && u.toString().isNotEmpty) urls.add(u.toString());
      }
      cache[id] = urls.isEmpty ? null : urls;
      return cache[id];
    } on NovelDownloadCancelled {
      rethrow;
    } catch (_) {
      cache[id] = null;
      return null;
    }
  }

  String? _sniffMime(List<int> bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF)
      return 'image/jpeg';
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47)
      return 'image/png';
    if (bytes.length >= 6 &&
        bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46)
      return 'image/gif';
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50)
      return 'image/webp';
    return null;
  }

  String _extForMime(String mime) {
    switch (mime) {
      case 'image/png':
        return 'png';
      case 'image/gif':
        return 'gif';
      case 'image/webp':
        return 'webp';
      default:
        return 'jpg';
    }
  }

  Future<Uint8List?> _downloadImageBytes(
    String url,
    NovelDownloadCancelToken? cancelToken,
  ) async {
    final dio = await _getImageDio();
    for (var attempt = 0; attempt < 3; attempt++) {
      cancelToken?.throwIfCancelled();
      try {
        final resp = await dio.get<List<int>>(
          url,
          options: Options(responseType: ResponseType.bytes),
          cancelToken: cancelToken?.dioToken,
        );
        cancelToken?.throwIfCancelled();
        final data = resp.data;
        if (data == null || data.isEmpty) continue;
        return Uint8List.fromList(data);
      } on DioException catch (e) {
        if (cancelToken?.isCancelled == true ||
            e.type == DioExceptionType.cancel) {
          throw const NovelDownloadCancelled();
        }
        final code = e.response?.statusCode;
        if (code == 403 || code == 404) return null;
        if (attempt < 2) {
          await Future<void>.delayed(
            Duration(milliseconds: 600 * (attempt + 1)),
          );
        }
      } catch (_) {
        cancelToken?.throwIfCancelled();
        if (attempt < 2) {
          await Future<void>.delayed(
            Duration(milliseconds: 600 * (attempt + 1)),
          );
        }
      }
    }
    return null;
  }

  Future<Uint8List> buildEpub(
    DownloadBook book, {
    void Function(NovelDownloadProgress)? onProgress,
    NovelDownloadCancelToken? cancelToken,
  }) async {
    cancelToken?.throwIfCancelled();
    final refs = <String, List<Object>>{};
    outer:
    for (final chapter in book.chapters) {
      cancelToken?.throwIfCancelled();
      for (final token in tokenizeNovel(chapter.novel.content)) {
        if (token.type == NovelTokenType.image) {
          final ref = token.imageRef!;
          final key = imageRefKey(ref, chapter.novel.id);
          if (!refs.containsKey(key)) {
            refs[key] = [ref, chapter.novel];
            if (refs.length >= 500) break outer;
          }
        }
      }
    }
    final refItems = refs.values.toList();
    final hasCover = book.coverUrl.trim().isNotEmpty;
    final totalImages = refItems.length + (hasCover ? 1 : 0);
    var done = 0;
    void report(String label) {
      final frac = totalImages == 0 ? 0.85 : 0.35 + 0.5 * (done / totalImages);
      onProgress?.call(NovelDownloadProgress(label, frac));
    }

    final contentImages = <String, EpubImage>{};
    EpubImage? coverImage;
    if (hasCover) {
      cancelToken?.throwIfCancelled();
      report('正在下载封面…');
      final bytes = await _downloadImageBytes(book.coverUrl, cancelToken);
      cancelToken?.throwIfCancelled();
      if (bytes != null) {
        final mime = _sniffMime(bytes);
        if (mime != null) {
          coverImage = EpubImage(
            fileName: 'cover.${_extForMime(mime)}',
            mime: mime,
            bytes: bytes,
          );
        }
      }
      done++;
      report('正在下载封面…');
    }

    if (refItems.isNotEmpty) {
      report('正在下载插图…');
      final illustCache = <String, List<String>?>{};
      var nextIndex = 0;

      Future<void> worker() async {
        while (true) {
          cancelToken?.throwIfCancelled();
          if (nextIndex >= refItems.length) return;
          final index = nextIndex++;
          final ref = refItems[index][0] as NovelImageRef;
          final novel = refItems[index][1] as DownloadNovel;
          var url = '';
          if (ref.kind == NovelImageKind.upload) {
            url = novel.uploadedImages[ref.id] ?? '';
          } else {
            final pages = await _fetchIllustPages(
              ref.id,
              illustCache,
              cancelToken,
            );
            if (pages != null && pages.isNotEmpty) {
              final idx = (ref.page - 1).clamp(0, pages.length - 1);
              url = pages[idx];
            }
          }
          cancelToken?.throwIfCancelled();
          if (url.trim().isNotEmpty) {
            final bytes = await _downloadImageBytes(url, cancelToken);
            cancelToken?.throwIfCancelled();
            if (bytes != null) {
              final mime = _sniffMime(bytes);
              if (mime != null) {
                final fileName =
                    '${ref.fileNameBase(novel.id)}.${_extForMime(mime)}';
                contentImages[imageRefKey(ref, novel.id)] = EpubImage(
                  fileName: fileName,
                  mime: mime,
                  bytes: bytes,
                );
              }
            }
          }
          done++;
          report('正在下载插图 $done/$totalImages');
        }
      }

      final workerCount = math.min(imageConcurrency, refItems.length);
      await Future.wait(List.generate(workerCount, (_) => worker()));
      cancelToken?.throwIfCancelled();
    }

    onProgress?.call(const NovelDownloadProgress('正在生成 EPUB…', 0.88));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    cancelToken?.throwIfCancelled();
    final bytesFuture = buildEpubInBackground(
      book,
      contentImages,
      coverImage,
    );
    // 图片字节已复制进可转移对象，释放主线程这一份，降低导出大合集时的峰值内存。
    contentImages.clear();
    coverImage = null;
    final bytes = await bytesFuture;
    cancelToken?.throwIfCancelled();
    onProgress?.call(const NovelDownloadProgress('正在整理 EPUB…', 0.99));
    cancelToken?.throwIfCancelled();
    onProgress?.call(const NovelDownloadProgress('EPUB 生成完成', 1));
    return bytes;
  }
}
