import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pixez/app/theme/novel_theme_store.dart';
import 'package:pixez/data/models/ban_comment_persist.dart';
import 'package:pixez/data/models/ban_illust_id.dart';
import 'package:pixez/data/models/ban_tag.dart';
import 'package:pixez/data/models/ban_user_id.dart';
import 'package:pixez/data/models/novel_persist.dart';
import 'package:pixez/data/models/novel_viewer_persist.dart';
import 'package:pixez/data/models/tags.dart';
import 'package:pixez/data/stores/mute_store.dart';
import 'package:pixez/data/stores/user_setting.dart';
import 'package:pixez/features/novel/history/novel_history_store.dart';
import 'package:pixez/features/novel/shelf/novel_watch_seen_store.dart';
import 'package:pixez/features/novel/reader/novel_progress_revision.dart';
import 'package:pixez/data/stores/tag_history_store.dart';

Uint8List _encodeBackupPayload(Map<String, dynamic> payload) {
  return Uint8List.fromList(utf8.encode(jsonEncode(payload)));
}

NovelBackupParseResult _parseBackupBytes(Uint8List bytes) {
  return NovelBackupService.parse(bytes);
}

/// 解析后的备份文件，供界面先预览确认，再执行恢复。
class NovelBackupParseResult {
  final String kind;
  final String title;
  final String message;
  final dynamic data;

  const NovelBackupParseResult({
    required this.kind,
    required this.title,
    required this.message,
    required this.data,
  });
}

class NovelBackupService {
  static const _appMarker = 'pixiv_novel_workshop';
  static const _typeMarker = 'full_backup';
  static const _schemaVersion = 2;

  static const _sensitiveFragments = [
    'token',
    'cookie',
    'password',
    'secret',
    'credential',
    'authorization',
    'access_key',
  ];

  static bool _isSensitiveKey(String key) {
    final lower = key.toLowerCase();
    return _sensitiveFragments.any(lower.contains);
  }

  static Map<String, dynamic>? _tagPrefValue(Object? value) {
    if (value is bool) return {'t': 'b', 'v': value};
    if (value is int) return {'t': 'i', 'v': value};
    if (value is double) return {'t': 'd', 'v': value};
    if (value is String) return {'t': 's', 'v': value};
    if (value is List<String>) return {'t': 'l', 'v': value};
    if (value is List) {
      return {'t': 'l', 'v': value.whereType<String>().toList()};
    }
    return null;
  }

  static Future<void> _writePref(
    SharedPreferences prefs,
    String key,
    Map<String, dynamic> spec,
  ) async {
    final type = spec['t'];
    final value = spec['v'];
    switch (type) {
      case 'b':
        if (value is bool) await prefs.setBool(key, value);
        break;
      case 'i':
        if (value is num) await prefs.setInt(key, value.toInt());
        break;
      case 'd':
        if (value is num) await prefs.setDouble(key, value.toDouble());
        break;
      case 's':
        if (value is String) await prefs.setString(key, value);
        break;
      case 'l':
        if (value is List) {
          await prefs.setStringList(key, value.whereType<String>().toList());
        }
        break;
    }
  }

  static Future<Map<String, dynamic>> _readMute() async {
    final userProvider = BanUserIdProvider();
    final illustProvider = BanIllustIdProvider();
    final tagProvider = BanTagProvider();
    final commentProvider = BanCommenProvider();
    await userProvider.open();
    await illustProvider.open();
    await tagProvider.open();
    await commentProvider.open();
    final users = await userProvider.getAllAccount();
    final illusts = await illustProvider.getAllAccount();
    final tags = await tagProvider.getAllAccount();
    final comments = await commentProvider.getAllAccount();
    return {
      'users': [
        for (final e in users) {'user_id': e.userId, 'name': e.name},
      ],
      'illusts': [
        for (final e in illusts) {'illust_id': e.illustId, 'name': e.name},
      ],
      'tags': [
        for (final e in tags)
          {'name': e.name, 'translate_name': e.translateName},
      ],
      'comments': [
        for (final e in comments) {'comment_id': e.commentId, 'name': e.name},
      ],
    };
  }

  /// 导出全部非敏感偏好（主题、阅读设置、网络设置、追更已看等）。
  /// 登录凭据等敏感 key 会被跳过。
  static Future<Map<String, dynamic>> buildPrefsSnapshot() async {
    final prefs = await SharedPreferences.getInstance();
    final taggedPrefs = <String, dynamic>{};
    for (final key in prefs.getKeys()) {
      if (_isSensitiveKey(key)) continue;
      final tagged = _tagPrefValue(prefs.get(key));
      if (tagged != null) taggedPrefs[key] = tagged;
    }
    return taggedPrefs;
  }

  /// 生成完整备份（偏好设置 + 阅读历史 + 阅读进度 + 搜索记录 + 屏蔽规则）。
  static Future<Uint8List> buildBackup() async {
    final taggedPrefs = await buildPrefsSnapshot();

    final historyProvider = NovelPersistProvider();
    await historyProvider.open();
    final historyRows = await historyProvider.getAllAccount();

    final progressProvider = NovelViewerPersistProvider();
    await progressProvider.open();
    final progressRows = await progressProvider.getAll();

    final tagProvider = TagsPersistProvider();
    await tagProvider.open();
    final tagRows = await tagProvider.getAllAccount();

    final mute = await _readMute();

    final payload = <String, dynamic>{
      'app': _appMarker,
      'type': _typeMarker,
      'schema': _schemaVersion,
      'createdAt': DateTime.now().toIso8601String(),
      'prefs': taggedPrefs,
      'history': [
        for (final e in historyRows)
          {
            'novel_id': e.novelId,
            'user_id': e.userId,
            'picture_url': e.pictureUrl,
            'time': e.time,
            'title': e.title,
            'user_name': e.userName,
          },
      ],
      'progress': [
        for (final e in progressRows)
          {'novel_id': e.novelId, 'offset': e.offset},
      ],
      'searchHistory': [
        for (final e in tagRows)
          {
            'name': e.name,
            'translated_name': e.translatedName,
            'type': e.type ?? 0,
          },
      ],
      'mute': mute,
    };
    return compute(_encodeBackupPayload, payload);
  }

  static Iterable<Map<String, dynamic>> _mapList(dynamic value) sync* {
    if (value is! List) return;
    for (final item in value) {
      if (item is Map) yield Map<String, dynamic>.from(item);
    }
  }

  static int _asInt(dynamic value, [int fallback = 0]) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static double _asDouble(dynamic value, [double fallback = 0]) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static String _backupTimeText(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    final l = dt.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
  }

  /// 在后台 Isolate 中解析备份文件，避免大文件阻塞界面。
  static Future<NovelBackupParseResult> parseAsync(Uint8List bytes) {
    return compute(_parseBackupBytes, bytes);
  }

  /// 解析并校验备份文件，支持新版完整备份和旧版历史/屏蔽规则文件。
  static NovelBackupParseResult parse(Uint8List bytes) {
    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(bytes));
    } catch (_) {
      throw const FormatException('备份文件格式不正确');
    }
    if (decoded is List) {
      final history = decoded;
      return NovelBackupParseResult(
        kind: 'legacy_history',
        title: '导入阅读历史？',
        message: '将把备份中的 ${history.length} 条阅读历史合并到当前设备，时间较新的记录会保留。',
        data: history,
      );
    }
    if (decoded is Map) {
      final map = Map<String, dynamic>.from(decoded);
      if (map['app'] == _appMarker && map['type'] == _typeMarker) {
        final schema = _asInt(map['schema'], 0);
        if (schema <= 0 || schema > _schemaVersion) {
          throw const FormatException('备份文件版本不兼容，请升级应用后再恢复');
        }
        final history = map['history'];
        final progress = map['progress'];
        final searchHistory = map['searchHistory'];
        if (history is! List ||
            progress is! List ||
            (schema >= 2 && searchHistory is! List)) {
          throw const FormatException('备份文件内容不完整');
        }
        final created = _backupTimeText(map['createdAt']?.toString());
        final parts = <String>[];
        if (created.isNotEmpty) parts.add('备份时间：$created');
        final counts = <String>[
          '阅读历史 ${history.length} 条',
          '阅读进度 ${progress.length} 条',
          if (searchHistory is List) '搜索记录 ${searchHistory.length} 条',
        ];
        parts.add(counts.join('、'));
        parts.add('设置与主题、阅读偏好、追更已看、屏蔽规则');
        return NovelBackupParseResult(
          kind: 'full',
          title: '恢复备份？',
          message: '将覆盖当前本地数据（${parts.join('；')}），是否继续？',
          data: map,
        );
      }
      if (map.containsKey('banillustid') ||
          map.containsKey('banuserid') ||
          map.containsKey('bantag')) {
        return NovelBackupParseResult(
          kind: 'legacy_mute',
          title: '导入屏蔽规则？',
          message: '将把备份中的屏蔽规则合并到当前设备。',
          data: map,
        );
      }
    }
    throw const FormatException('无法识别的备份文件');
  }

  /// 恢复全部非敏感偏好；登录凭据等敏感 key 保持本机原值不动。
  static Future<void> restorePrefsSnapshot(Map<String, dynamic> backup) async {
    final prefs = await SharedPreferences.getInstance();
    final tagged = backup['prefs'];
    if (tagged is! Map) return;
    final backupKeys = <String>{};
    for (final entry in tagged.entries) {
      final key = entry.key.toString();
      if (_isSensitiveKey(key)) continue;
      if (entry.value is! Map) continue;
      final spec = Map<String, dynamic>.from(entry.value as Map);
      await _writePref(prefs, key, spec);
      backupKeys.add(key);
    }
    if (backupKeys.isEmpty) return;
    for (final key in prefs.getKeys().toList()) {
      if (_isSensitiveKey(key)) continue;
      if (!backupKeys.contains(key)) {
        await prefs.remove(key);
      }
    }
  }

  static Future<void> _restoreHistory(List<dynamic> rows) async {
    final provider = NovelPersistProvider();
    await provider.open();
    await provider.deleteAll();
    for (final item in rows) {
      if (item is! Map) continue;
      final m = Map<String, dynamic>.from(item);
      await provider.insert(
        NovelPersist(
          novelId: _asInt(m['novel_id']),
          userId: _asInt(m['user_id']),
          pictureUrl: m['picture_url']?.toString() ?? '',
          time: _asInt(m['time']),
          title: m['title']?.toString() ?? '',
          userName: m['user_name']?.toString() ?? '',
        ),
      );
    }
  }

  static Future<void> _restoreProgress(List<dynamic> rows) async {
    final provider = NovelViewerPersistProvider();
    await provider.open();
    await provider.deleteAll();
    for (final item in rows) {
      if (item is! Map) continue;
      final m = Map<String, dynamic>.from(item);
      await provider.insert(
        NovelViewerPersist(
          novelId: _asInt(m['novel_id']),
          offset: _asDouble(m['offset']).clamp(0.0, 1.0),
        ),
      );
    }
    notifyNovelProgressChanged();
  }

  static Future<void> _restoreSearchHistory(List<dynamic> rows) async {
    final tags = <TagsPersist>[];
    for (final item in rows) {
      if (item is! Map) continue;
      final m = Map<String, dynamic>.from(item);
      final name = m['name']?.toString().trim() ?? '';
      if (name.isEmpty) continue;
      tags.add(
        TagsPersist(
          name: name,
          translatedName:
              m['translated_name']?.toString() ??
              m['translatedName']?.toString() ??
              '',
        )..type = _asInt(m['type'], 1),
      );
    }
    final provider = TagsPersistProvider();
    await provider.open();
    await provider.replaceAll(tags);
  }

  static Future<void> _restoreMute(
    Map<String, dynamic>? mute, {
    required bool replace,
  }) async {
    final map = mute ?? const <String, dynamic>{};
    final userProvider = BanUserIdProvider();
    final illustProvider = BanIllustIdProvider();
    final tagProvider = BanTagProvider();
    final commentProvider = BanCommenProvider();
    await userProvider.open();
    await illustProvider.open();
    await tagProvider.open();
    await commentProvider.open();
    if (replace) {
      await userProvider.deleteAll();
      await illustProvider.deleteAll();
      await tagProvider.deleteAll();
      await commentProvider.deleteAll();
    }

    final existingUsers = replace
        ? <String>{}
        : (await userProvider.getAllAccount())
              .map((e) => e.userId ?? '')
              .toSet();
    for (final m in _mapList(map['users'] ?? map['banuserid'])) {
      final id = m['user_id']?.toString() ?? '';
      if (id.isEmpty || !existingUsers.add(id)) continue;
      await userProvider.insert(
        BanUserIdPersist(userId: id, name: m['name']?.toString() ?? ''),
      );
    }

    final existingIllusts = replace
        ? <String>{}
        : (await illustProvider.getAllAccount()).map((e) => e.illustId).toSet();
    for (final m in _mapList(map['illusts'] ?? map['banillustid'])) {
      final id = m['illust_id']?.toString() ?? '';
      if (id.isEmpty || !existingIllusts.add(id)) continue;
      await illustProvider.insert(
        BanIllustIdPersist(illustId: id, name: m['name']?.toString() ?? ''),
      );
    }

    final existingTags = replace
        ? <String>{}
        : (await tagProvider.getAllAccount()).map((e) => e.name).toSet();
    for (final m in _mapList(map['tags'] ?? map['bantag'])) {
      final name = m['name']?.toString() ?? '';
      if (name.isEmpty || !existingTags.add(name)) continue;
      await tagProvider.insert(
        BanTagPersist(
          name: name,
          translateName:
              m['translate_name']?.toString() ??
              m['translateName']?.toString() ??
              name,
        ),
      );
    }

    final existingComments = replace
        ? <String>{}
        : (await commentProvider.getAllAccount())
              .map((e) => e.commentId)
              .toSet();
    for (final m in _mapList(map['comments'] ?? map['banComments'])) {
      final id = m['comment_id']?.toString() ?? '';
      if (id.isEmpty || !existingComments.add(id)) continue;
      await commentProvider.insert(
        BanCommentPersist(commentId: id, name: m['name']?.toString() ?? ''),
      );
    }
  }

  static Future<void> _refreshAfterRestore(WidgetRef ref) async {
    await ref.read(novelThemeStoreProvider.notifier).init();
    final userSetting = ref.read(userSettingProvider.notifier);
    await userSetting.askInit();
    await userSetting.init();
    await ref.read(novelHistoryStoreProvider.notifier).fetch();
    await ref.read(tagHistoryStoreProvider.notifier).fetch();
    await ref.read(novelWatchSeenStoreProvider.notifier).init(force: true);
    final mute = ref.read(muteStoreProvider.notifier);
    await mute.fetchBanAI();
    await mute.fetchBanUserIds();
    await mute.fetchBanIllusts();
    await mute.fetchBanTags();
    await mute.fetchBanComments();
  }

  /// 执行恢复，返回给用户的结果提示。
  static Future<String> apply(
    WidgetRef ref,
    NovelBackupParseResult result,
  ) async {
    switch (result.kind) {
      case 'full':
        final map = Map<String, dynamic>.from(result.data as Map);
        await restorePrefsSnapshot(map);
        final history = map['history'] as List? ?? const [];
        final progress = map['progress'] as List? ?? const [];
        final searchHistory = map['searchHistory'];
        final mute = map['mute'] is Map
            ? Map<String, dynamic>.from(map['mute'] as Map)
            : null;
        await _restoreHistory(history);
        await _restoreProgress(progress);
        if (searchHistory is List) {
          await _restoreSearchHistory(searchHistory);
        }
        await _restoreMute(mute, replace: true);
        await _refreshAfterRestore(ref);
        final counts = <String>[
          '历史 ${history.length} 条',
          '进度 ${progress.length} 条',
          if (searchHistory is List) '搜索记录 ${searchHistory.length} 条',
        ];
        return '已恢复备份：${counts.join('、')}';
      case 'legacy_history':
        final rows = result.data as List;
        final provider = NovelPersistProvider();
        await provider.open();
        await provider.mergeHistory(
          rows.whereType<Map>().map(
            (e) => NovelPersist.fromJson(Map<String, dynamic>.from(e)),
          ),
        );
        await ref.read(novelHistoryStoreProvider.notifier).fetch();
        return '已导入阅读历史';
      case 'legacy_mute':
        final map = Map<String, dynamic>.from(result.data as Map);
        await _restoreMute(map, replace: false);
        final mute = ref.read(muteStoreProvider.notifier);
        await mute.fetchBanAI();
        await mute.fetchBanUserIds();
        await mute.fetchBanIllusts();
        await mute.fetchBanTags();
        await mute.fetchBanComments();
        return '已导入屏蔽规则';
      default:
        throw const FormatException('无法识别的备份文件');
    }
  }
}
