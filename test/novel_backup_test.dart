import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pixez/data/models/tags.dart';
import 'package:pixez/features/novel/settings/novel_backup_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Uint8List jsonBytes(Map<String, dynamic> map) =>
    Uint8List.fromList(utf8.encode(jsonEncode(map)));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('backup prefs', () {
    test('snapshots all non-sensitive keys and preserves sensitive keys on restore', () async {
      SharedPreferences.setMockInitialValues({
        'novel_theme_day_preset': 'warm_paper',
        'novel_theme_day_reader_bg': 0xFFF7F6F2,
        'novel_reader_font_size': 19.5,
        'novel_reader_follow_system_brightness': false,
        'novel_watch_seen_v1': '{"1":{"content_id":10,"count":2}}',
        'novel_reader_bookmarks_42': '[]',
        'network_mode_app_api_pixiv_net': 'proxy',
        'proxy_url': 'http://127.0.0.1:7890',
        'some_string_list': ['a', 'b'],
        'theme_mode': 2,
        // 登录凭据类 key：不进入备份。
        'access_token': 'secret-access',
        'refresh_token': 'secret-refresh',
        'cookie_value': 'secret-cookie',
      });
      final snapshot = await NovelBackupService.buildPrefsSnapshot();
      expect(snapshot.containsKey('access_token'), isFalse);
      expect(snapshot.containsKey('refresh_token'), isFalse);
      expect(snapshot.containsKey('cookie_value'), isFalse);
      expect(snapshot['novel_theme_day_preset'], {'t': 's', 'v': 'warm_paper'});
      expect(snapshot['novel_theme_day_reader_bg'], {
        't': 'i',
        'v': 0xFFF7F6F2,
      });
      expect(snapshot['novel_reader_font_size'], {'t': 'd', 'v': 19.5});
      expect(snapshot['novel_watch_seen_v1'], {
        't': 's',
        'v': '{"1":{"content_id":10,"count":2}}',
      });
      expect(snapshot['some_string_list'], {
        't': 'l',
        'v': ['a', 'b'],
      });

      // 模拟另一台设备：已有不同的偏好与本机登录凭据。
      SharedPreferences.setMockInitialValues({
        'novel_reader_font_size': 12.0,
        'novel_theme_day_preset': 'custom_local',
        'obsolete_key': true,
        'access_token': 'device-access-token',
        'refresh_token': 'device-refresh-token',
      });
      await NovelBackupService.restorePrefsSnapshot({'prefs': snapshot});
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('novel_theme_day_preset'), 'warm_paper');
      expect(prefs.getInt('novel_theme_day_reader_bg'), 0xFFF7F6F2);
      expect(prefs.getDouble('novel_reader_font_size'), 19.5);
      expect(
        prefs.getString('novel_watch_seen_v1'),
        '{"1":{"content_id":10,"count":2}}',
      );
      expect(prefs.getStringList('some_string_list'), ['a', 'b']);
      expect(prefs.containsKey('obsolete_key'), isFalse);
      // 敏感凭据保持本机当前登录态，不被备份覆盖也不被清除。
      expect(prefs.getString('access_token'), 'device-access-token');
      expect(prefs.getString('refresh_token'), 'device-refresh-token');
    });
  });

  group('backup parse', () {
    Map<String, dynamic> payload({int schema = 2, bool includeSearch = true}) =>
        {
          'app': 'pixiv_novel_workshop',
          'type': 'full_backup',
          'schema': schema,
          'createdAt': '2027-01-01T10:00:00.000',
          'prefs': {},
          'history': [
            {'novel_id': 1},
          ],
          'progress': [
            {'novel_id': 1, 'offset': 0.5},
            {'novel_id': 2, 'offset': 0.2},
          ],
          if (includeSearch)
            'searchHistory': [
              {'name': '转生', 'translated_name': '', 'type': 1},
              {'name': '魔女', 'translated_name': '', 'type': 1},
            ],
          'mute': {'users': [], 'illusts': [], 'tags': [], 'comments': []},
        };

    test('formats a complete summary including search history', () {
      final result = NovelBackupService.parse(jsonBytes(payload()));
      expect(result.kind, 'full');
      expect(result.message, contains('阅读历史 1 条'));
      expect(result.message, contains('阅读进度 2 条'));
      expect(result.message, contains('搜索记录 2 条'));
      expect(result.message, contains('追更已看'));
    });

    test('parses backup in a background isolate', () async {
      final result = await NovelBackupService.parseAsync(jsonBytes(payload()));
      expect(result.kind, 'full');
      expect(result.message, contains('阅读历史 1 条'));
      expect(result.message, contains('搜索记录 2 条'));
    });

    test('still reads old schema 1 backups without search history', () {
      final result = NovelBackupService.parse(
        jsonBytes(payload(schema: 1, includeSearch: false)),
      );
      expect(result.kind, 'full');
      expect(result.message, isNot(contains('搜索记录')));
    });

    test('rejects schema 2 backups missing search history', () {
      expect(
        () =>
            NovelBackupService.parse(jsonBytes(payload(includeSearch: false))),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejects newer schema versions', () {
      expect(
        () => NovelBackupService.parse(jsonBytes(payload(schema: 3))),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('search history storage', () {
    test('replaceAll keeps newest-first order and fields', () async {
      sqfliteFfiInit();
      final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      addTearDown(db.close);
      await db.execute('''CREATE TABLE tag (
        _id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        translated_name TEXT NOT NULL,
        type INTEGER)''');
      await db.insert('tag', {'name': '旧记录', 'translated_name': '', 'type': 1});
      final provider = TagsPersistProvider()..db = db;
      await provider.replaceAll([
        TagsPersist(name: '最新', translatedName: '最新')..type = 1,
        TagsPersist(name: '较早', translatedName: '')..type = 1,
        TagsPersist(name: '最早', translatedName: '')..type = 0,
      ]);
      final rows = await provider.getAllAccount();
      expect(rows.map((e) => e.name), ['最新', '较早', '最早']);
      expect(rows.map((e) => e.type), [1, 1, 0]);
      expect(rows.first.translatedName, '最新');
    });
  });
}
