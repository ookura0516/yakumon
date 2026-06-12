import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// ヤクモンの学習記録を端末内に保存する sqflite ラッパー。
/// サーバーは持たず、すべてローカルに保存する。
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const _dbName = 'yakumon.db';
  static const _dbVersion = 1;

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, _dbName);
    return openDatabase(path, version: _dbVersion, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    // 1問ごとの回答ログ（苦手分析・復習・進捗の基礎データ）。
    await db.execute('''
      CREATE TABLE answer_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        question_id TEXT NOT NULL,
        subject TEXT NOT NULL,
        is_correct INTEGER NOT NULL,
        answered_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
        'CREATE INDEX idx_answer_question ON answer_log(question_id)');
    await db.execute('CREATE INDEX idx_answer_subject ON answer_log(subject)');

    // 暗記カードの習熟度（Leitner方式のボックス番号）。
    await db.execute('''
      CREATE TABLE card_review (
        card_id TEXT PRIMARY KEY,
        box INTEGER NOT NULL,
        last_reviewed INTEGER NOT NULL
      )
    ''');
  }

  // ───────── 回答ログ ─────────

  Future<void> insertAnswer({
    required String questionId,
    required String subject,
    required bool isCorrect,
    required int answeredAt,
  }) async {
    final db = await database;
    await db.insert('answer_log', {
      'question_id': questionId,
      'subject': subject,
      'is_correct': isCorrect ? 1 : 0,
      'answered_at': answeredAt,
    });
  }

  /// すべての回答ログ（新しい順）。
  Future<List<Map<String, Object?>>> getAllAnswers() async {
    final db = await database;
    return db.query('answer_log', orderBy: 'answered_at DESC');
  }

  /// 各問題の「最新の回答が正解だったか」を questionId → isCorrect で返す。
  /// 復習モード（最後に間違えた問題）の判定に用いる。
  Future<Map<String, bool>> getLatestCorrectByQuestion() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT a.question_id AS qid, a.is_correct AS ok
      FROM answer_log a
      JOIN (
        SELECT question_id, MAX(answered_at) AS m
        FROM answer_log GROUP BY question_id
      ) t ON a.question_id = t.question_id AND a.answered_at = t.m
    ''');
    final map = <String, bool>{};
    for (final r in rows) {
      map[r['qid'] as String] = (r['ok'] as int) == 1;
    }
    return map;
  }

  Future<void> clearAnswers() async {
    final db = await database;
    await db.delete('answer_log');
  }

  // ───────── カード習熟度 ─────────

  Future<Map<String, int>> getCardBoxes() async {
    final db = await database;
    final rows = await db.query('card_review');
    return {for (final r in rows) r['card_id'] as String: r['box'] as int};
  }

  Future<void> setCardBox({
    required String cardId,
    required int box,
    required int reviewedAt,
  }) async {
    final db = await database;
    await db.insert(
      'card_review',
      {'card_id': cardId, 'box': box, 'last_reviewed': reviewedAt},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> clearCardReviews() async {
    final db = await database;
    await db.delete('card_review');
  }

  Future<void> clearAll() async {
    await clearAnswers();
    await clearCardReviews();
  }
}
