import 'package:flutter_test/flutter_test.dart';
import 'package:pixez/data/models/novel_persist.dart';
import 'package:pixez/data/models/novel_viewer_persist.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('history insert upserts on novel_id with a single statement', () async {
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    addTearDown(db.close);
    await db.execute('''CREATE TABLE Novelpersist (
      id INTEGER PRIMARY KEY AUTOINCREMENT, novel_id INTEGER NOT NULL,
      user_id INTEGER NOT NULL, picture_url TEXT NOT NULL, title TEXT NOT NULL,
      user_name TEXT NOT NULL, time INTEGER NOT NULL)''');
    await db.execute(
      'CREATE UNIQUE INDEX idx_novelpersist_novel_id ON Novelpersist(novel_id)',
    );
    final provider = NovelPersistProvider()..db = db;

    await provider.insert(
      NovelPersist(
        id: 999,
        novelId: 10,
        userId: 1,
        pictureUrl: '',
        title: 'old',
        userName: 'author',
        time: 100,
      ),
    );
    final first = await provider.getAccount(10);
    expect(first?.time, 100);

    await provider.insert(
      NovelPersist(
        id: 888,
        novelId: 10,
        userId: 1,
        pictureUrl: '',
        title: 'new',
        userName: 'author',
        time: 200,
      ),
    );
    final rows = await provider.getAllAccount();
    expect(rows, hasLength(1));
    expect(rows.single.novelId, 10);
    expect(rows.single.time, 200);
    expect(rows.single.title, 'new');
    expect(rows.single.id, isNot(999));
  });

  test('viewer progress insert upserts on novel_id', () async {
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    addTearDown(db.close);
    await db.execute('''CREATE TABLE NovelViewerPersist (
      id INTEGER PRIMARY KEY AUTOINCREMENT, novel_id INTEGER NOT NULL,
      offset REAL NOT NULL)''');
    await db.execute(
      'CREATE UNIQUE INDEX idx_novelviewerpersist_novel_id ON NovelViewerPersist(novel_id)',
    );
    final provider = NovelViewerPersistProvider()..db = db;

    await provider.insert(NovelViewerPersist(novelId: 7, offset: 10));
    await provider.insert(NovelViewerPersist(novelId: 7, offset: 25.5));
    final rows = await db.query('NovelViewerPersist');
    expect(rows, hasLength(1));
    expect(rows.single['novel_id'], 7);
    expect(rows.single['offset'], 25.5);
    expect((await provider.getNovelPersistById(7))?.offset, 25.5);
  });
}
