import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ookura_badges/ookura_badges.dart';

import '../data/flashcards.dart';
import '../data/questions.dart';
import '../data/study_chart_data.dart';
import '../db/database_helper.dart';
import '../models/models.dart';
import '../rewards/badge_sync.dart';
import '../rewards/widget_sync.dart';
import '../rewards/wrapped_provider.dart';

/// 演習セッションの出題フィルタ。
enum QuizFilter { all, unanswered, wrong }

class _Log {
  final Subject subject;
  final bool correct;
  final DateTime at;
  _Log(this.subject, this.correct, this.at);
}

/// アプリ全体の学習状態。問題・カードは静的データ、成績は端末内DBに保存。
class StudyProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  final List<Question> _questions = List.unmodifiable(kQuestions);
  final List<Flashcard> _cards = List.unmodifiable(kFlashcards);

  List<_Log> _logs = [];
  Map<String, bool> _latestCorrect = {}; // questionId → 最新回答が正解か
  Map<String, int> _cardBoxes = {}; // cardId → Leitnerボックス
  bool _loading = true;

  bool get loading => _loading;
  List<Question> get questions => _questions;
  List<Flashcard> get cards => _cards;

  /// ④称号のうち、直近の同期で新たに解除されたもの（UIが消費して演出に使う）。
  final List<Badge> _pendingBadgeUnlocks = [];

  /// 直近の解除分を取り出してクリアする（呼び出しごとに空になる）。
  List<Badge> consumePendingUnlocks() {
    if (_pendingBadgeUnlocks.isEmpty) return const [];
    final out = List<Badge>.of(_pendingBadgeUnlocks);
    _pendingBadgeUnlocks.clear();
    return out;
  }

  Future<void> init() async {
    await _reload();
    _loading = false;
    notifyListeners();
    // ①④⑨横断: 起動時に称号エンジンとホームWidgetを実データへ同期する。
    // 解除演出は起動時は出さない（静かに整合を取る）。
    syncBadges(this, markTodayStudy: answeredToday > 0);
    unawaited(publishYakumonWidget(this));
  }

  Future<void> _reload() async {
    final rows = await _db.getAllAnswers();
    _logs = rows
        .map((r) => _Log(
              subjectFromKey(r['subject'] as String),
              (r['is_correct'] as int) == 1,
              DateTime.fromMillisecondsSinceEpoch(r['answered_at'] as int),
            ))
        .toList();
    _latestCorrect = await _db.getLatestCorrectByQuestion();
    _cardBoxes = await _db.getCardBoxes();
  }

  // ───────── 集計 ─────────

  int get totalQuestions => _questions.length;
  int get totalAnswered => _logs.length;

  /// 振り返りグラフ用の回答ログ（日時と正誤）。
  List<AnswerLog> get answerLogs =>
      _logs.map((l) => AnswerLog(l.at, l.correct)).toList();
  int get totalCorrect => _logs.where((l) => l.correct).length;
  double get overallAccuracy =>
      totalAnswered == 0 ? 0 : totalCorrect / totalAnswered;

  /// 一度でも回答した問題数（ユニーク）。
  int get distinctAnswered => _latestCorrect.length;
  double get coverage =>
      totalQuestions == 0 ? 0 : distinctAnswered / totalQuestions;

  /// 最新回答が正解の問題数（正答網羅の分子）。
  int get masteredQuestionCount =>
      _latestCorrect.values.where((c) => c).length;

  /// 回答実績のある分野数（分野網羅の分子）。
  int get subjectsWithDataCount =>
      Subject.values.where((s) => statOf(s).hasData).length;

  /// Wrapped 用の回答スナップショット（純データ）。
  List<StudyAnswer> get studyAnswers =>
      _logs.map((l) => StudyAnswer(l.subject, l.correct, l.at)).toList();

  /// 直近7日間に回答したログ。
  Iterable<_Log> get _weeklyLogs {
    final since =
        DateTime.now().subtract(const Duration(days: 7));
    return _logs.where((l) => l.at.isAfter(since));
  }

  /// 直近7日間の回答数。
  int get weeklyAnswered => _weeklyLogs.length;

  /// 直近7日間の正答率（回答が無ければ 0）。
  double get weeklyAccuracy {
    final logs = _weeklyLogs.toList();
    if (logs.isEmpty) return 0;
    final correct = logs.where((l) => l.correct).length;
    return correct / logs.length;
  }

  List<Question> questionsOf(Subject s) =>
      _questions.where((q) => q.subject == s).toList();

  SubjectStat statOf(Subject s) {
    final subjectLogs = _logs.where((l) => l.subject == s);
    final answered = subjectLogs.length;
    final correct = subjectLogs.where((l) => l.correct).length;
    return SubjectStat(
      subject: s,
      total: questionsOf(s).length,
      answered: answered,
      correct: correct,
    );
  }

  List<SubjectStat> get allStats =>
      Subject.values.map(statOf).toList();

  /// 苦手分野（回答実績があり正答率が低い順）。
  List<SubjectStat> get weakSubjects {
    final withData = allStats.where((s) => s.hasData).toList()
      ..sort((a, b) => a.accuracy.compareTo(b.accuracy));
    return withData;
  }

  /// 最後の回答が不正解だった問題（復習対象）。
  List<Question> get reviewQuestions => _questions
      .where((q) => _latestCorrect[q.id] == false)
      .toList();

  int get reviewCount => reviewQuestions.length;

  bool isAnswered(String questionId) => _latestCorrect.containsKey(questionId);
  bool? latestCorrect(String questionId) => _latestCorrect[questionId];

  /// 今日回答した問題数。
  int get answeredToday {
    final now = DateTime.now();
    return _logs
        .where((l) =>
            l.at.year == now.year &&
            l.at.month == now.month &&
            l.at.day == now.day)
        .length;
  }

  /// 連続学習日数（今日または昨日から遡って連続している日数）。
  int get streakDays {
    if (_logs.isEmpty) return 0;
    final days = <DateTime>{
      for (final l in _logs) DateTime(l.at.year, l.at.month, l.at.day)
    };
    final today = DateTime.now();
    var cursor = DateTime(today.year, today.month, today.day);
    if (!days.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!days.contains(cursor)) return 0;
    }
    var streak = 0;
    while (days.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  // ───────── 出題セッションの生成 ─────────

  List<Question> buildSession({
    Subject? subject,
    int count = 10,
    QuizFilter filter = QuizFilter.all,
  }) {
    var pool = subject == null
        ? List<Question>.from(_questions)
        : questionsOf(subject);

    switch (filter) {
      case QuizFilter.unanswered:
        pool = pool.where((q) => !isAnswered(q.id)).toList();
        break;
      case QuizFilter.wrong:
        pool = pool.where((q) => _latestCorrect[q.id] == false).toList();
        break;
      case QuizFilter.all:
        break;
    }
    pool.shuffle();
    if (count > 0 && pool.length > count) {
      return pool.sublist(0, count);
    }
    return pool;
  }

  /// ホームの「おまかせ演習」。未回答→復習対象→その他の順で優先し、苦手分野を厚めに。
  List<Question> recommendedSession({int count = 10}) {
    final wrong = _questions
        .where((q) => _latestCorrect[q.id] == false)
        .toList()
      ..shuffle();
    final unanswered =
        _questions.where((q) => !isAnswered(q.id)).toList()..shuffle();
    final rest = _questions
        .where((q) => _latestCorrect[q.id] == true)
        .toList()
      ..shuffle();

    final result = <Question>[];
    for (final group in [wrong, unanswered, rest]) {
      for (final q in group) {
        if (result.length >= count) break;
        result.add(q);
      }
    }
    return result;
  }

  // ───────── 記録 ─────────

  Future<void> recordAnswer(Question q, bool correct) async {
    final now = DateTime.now();
    await _db.insertAnswer(
      questionId: q.id,
      subject: q.subject.key,
      isCorrect: correct,
      answeredAt: now.millisecondsSinceEpoch,
    );
    _logs.insert(0, _Log(q.subject, correct, now));
    _latestCorrect[q.id] = correct;
    notifyListeners();
    // ①④⑨横断: 称号エンジンへ同期し、新規解除を保留（UIが演出）。Widget も更新。
    _pendingBadgeUnlocks.addAll(syncBadges(this, markTodayStudy: true));
    unawaited(publishYakumonWidget(this));
  }

  // ───────── 暗記カード ─────────

  List<String> get deckNames {
    final seen = <String>[];
    for (final c in _cards) {
      if (!seen.contains(c.deck)) seen.add(c.deck);
    }
    return seen;
  }

  List<Flashcard> cardsOfDeck(String deck) =>
      _cards.where((c) => c.deck == deck).toList();

  int cardBox(String cardId) => _cardBoxes[cardId] ?? 0;

  /// デッキの習得率（ボックス2以上＝「覚えた」を習得とみなす）。
  double deckMastery(String deck) {
    final cs = cardsOfDeck(deck);
    if (cs.isEmpty) return 0;
    final mastered = cs.where((c) => (_cardBoxes[c.id] ?? 0) >= 2).length;
    return mastered / cs.length;
  }

  int get masteredCardCount =>
      _cards.where((c) => (_cardBoxes[c.id] ?? 0) >= 2).length;

  Future<void> markCard(Flashcard card, {required bool known}) async {
    final current = _cardBoxes[card.id] ?? 0;
    final next = known ? (current + 1).clamp(0, 5) : 0;
    await _db.setCardBox(
      cardId: card.id,
      box: next,
      reviewedAt: DateTime.now().millisecondsSinceEpoch,
    );
    _cardBoxes[card.id] = next;
    notifyListeners();
  }

  // ───────── リセット ─────────

  Future<void> resetAll() async {
    await _db.clearAll();
    await _reload();
    notifyListeners();
  }

  /// バックアップ復元後などにDBから状態を再読込する。
  Future<void> reload() async {
    await _reload();
    notifyListeners();
  }
}
