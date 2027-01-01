import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_cache_manager_dio/flutter_cache_manager_dio.dart';

/// Keep the existing disk cache, but normalize unknown transfer sizes to null.
/// The Dio adapter uses -1, which is invalid for Flutter's ImageChunkEvent.
class PixivCacheManager extends CacheManager {
  static PixivCacheManager? _instance;

  static PixivCacheManager get instance {
    final instance = _instance;
    if (instance == null) {
      throw StateError('PixivCacheManager.initialize() has not been called');
    }
    return instance;
  }

  /// Only the first call creates the manager; replace the Dio adapter to
  /// change network settings afterwards.
  static void initialize(Dio dio) {
    if (_instance != null) return;
    _instance = PixivCacheManager._(dio);
    unawaited(_trimLegacyCacheIfNeeded());
  }

  PixivCacheManager._(Dio dio)
    : super(Config(
        DioCacheManager.key,
        fileService: _ImageFileService(dio),
        stalePeriod: const Duration(days: 5),
        maxNrOfCacheObjects: 40,
      ));

  /// 旧版本没有限制缓存上限，升级后如果历史缓存过大，直接清空一次图片缓存。
  static Future<void> _trimLegacyCacheIfNeeded() async {
    const maxBytes = 60 * 1024 * 1024;
    try {
      final temp = await getTemporaryDirectory();
      final dir = Directory('${temp.path}/${DioCacheManager.key}');
      if (!await dir.exists()) return;
      var total = 0;
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File) total += await entity.length();
      }
      if (total > maxBytes) {
        await _instance?.emptyCache();
      }
    } catch (_) {}
  }
}

class _ImageFileService extends DioHttpFileService {
  _ImageFileService(super.dio);

  @override
  Future<FileServiceResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    return _ImageResponse(await super.get(url, headers: headers));
  }
}

class _ImageResponse implements FileServiceResponse {
  _ImageResponse(this.response);
  final FileServiceResponse response;

  @override
  int? get contentLength {
    final length = response.contentLength;
    return length == null || length < 0 ? null : length;
  }

  @override
  String get fileExtension {
    try {
      return response.fileExtension;
    } catch (_) {
      // Cache an unlisted image MIME type without guessing its extension.
      // Flutter's decoder still validates the actual image bytes.
      return '';
    }
  }

  @override
  Stream<List<int>> get content => response.content;
  @override
  String? get eTag => response.eTag;
  @override
  int get statusCode => response.statusCode;
  @override
  DateTime get validTill => response.validTill;
}
