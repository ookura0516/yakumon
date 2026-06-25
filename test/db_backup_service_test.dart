import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:yakumon/services/db_backup_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  Future<Database> openTestDb() async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, v) async {
          await db.execute('''
            CREATE TABLE answer_log (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              question_id TEXT NOT NULL,
              subject TEXT NOT NULL,
              is_correct INTEGER NOT NULL,
              answered_at INTEGER NOT NULL
            )''');
          await db.execute('''
            CREATE TABLE card_review (
              card_id TEXT PRIMARY KEY,
              box INTEGER NOT NULL,
              last_reviewed INTEGER NOT NULL
            )''');
        },
      ),
    );
    return db;
  }

  DbBackupService serviceFor(Database db) => DbBackupService(
        appId: 'yakumon',
        tables: ['answer_log', 'card_review'],
        openDb: () async => db,
      );

  test('エクスポート→インポートで回答ログ・カード習熟度が往復する', () async {
    final db = await openTestDb();
    await db.insert('answer_log', {
      'question_id': 'q1',
      'subject': 'pharmacology',
      'is_correct': 1,
      'answered_at': 1000,
    });
    await db.insert('answer_log', {
      'question_id': 'q2',
      'subject': 'law',
      'is_correct': 0,
      'answered_at': 2000,
    });
    await db.insert('card_review', {
      'card_id': 'c1',
      'box': 3,
      'last_reviewed': 5000,
    });

    final svc = serviceFor(db);
    final json = await svc.exportToJsonString();
    expect(json, contains('"app": "yakumon"'));
    expect(json, contains('pharmacology'));

    // 全削除してから復元
    await db.delete('answer_log');
    await db.delete('card_review');
    expect((await db.query('answer_log')), isEmpty);

    final result = await svc.importFromString(json);
    expect(result.restoredRows, 3);
    expect((await db.query('answer_log')).length, 2);
    expect((await db.query('card_review')).first['box'], 3);
    await db.close();
  });

  test('別アプリのバックアップは拒否される', () async {
    final db = await openTestDb();
    final svc = serviceFor(db);
    expect(
      () => svc.importFromString('{"app":"komame","schema":1,"data":{}}'),
      throwsA(isA<BackupException>()),
    );
    await db.close();
  });

  test('壊れた JSON は例外になる', () async {
    final db = await openTestDb();
    final svc = serviceFor(db);
    expect(
      () => svc.importFromString('not json'),
      throwsA(isA<BackupException>()),
    );
    await db.close();
  });
}
