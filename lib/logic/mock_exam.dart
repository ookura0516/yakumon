import 'dart:math';

import '../models/models.dart';

/// 模試の設定と、出題セットの組み立て（純粋関数・テスト対象）。
///
/// 本試験と同じく**全分野からまんべんなく**出したいので、分野ごとに枠を割り、
/// 足りない分野があれば余りを他分野で埋める。
class MockExam {
  const MockExam({required this.questionCount, required this.limit});

  /// 出題数。
  final int questionCount;

  /// 制限時間。
  final Duration limit;

  static const presets = <MockExam>[
    MockExam(questionCount: 21, limit: Duration(minutes: 10)),
    MockExam(questionCount: 35, limit: Duration(minutes: 20)),
    MockExam(questionCount: 70, limit: Duration(minutes: 40)),
  ];

  String get label => '$questionCount問 / ${limit.inMinutes}分';

  /// 分野ごとに均等割りしてランダム抽出する。
  /// [seed] を渡すと同じ問題セットを再現できる（テスト用）。
  static List<Question> pick(List<Question> pool, int count, {int? seed}) {
    if (pool.isEmpty || count <= 0) return const [];
    final rng = Random(seed);

    final bySubject = <Subject, List<Question>>{};
    for (final q in pool) {
      (bySubject[q.subject] ??= []).add(q);
    }
    for (final list in bySubject.values) {
      list.shuffle(rng);
    }

    final subjects = bySubject.keys.toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    final picked = <Question>[];
    final cursor = {for (final s in subjects) s: 0};

    // 分野を順に1問ずつ取っていく（ラウンドロビン）。
    // 枯れた分野は飛ばすので、偏りは自然に他分野へ回る。
    var exhausted = false;
    while (picked.length < count && !exhausted) {
      exhausted = true;
      for (final s in subjects) {
        if (picked.length >= count) break;
        final list = bySubject[s]!;
        final i = cursor[s]!;
        if (i >= list.length) continue;
        picked.add(list[i]);
        cursor[s] = i + 1;
        exhausted = false;
      }
    }

    picked.shuffle(rng);
    return picked;
  }

  /// 分野ごとの正誤内訳。
  static Map<Subject, ({int correct, int total})> breakdown(
      List<Question> questions, List<bool> correctFlags) {
    final out = <Subject, ({int correct, int total})>{};
    for (var i = 0; i < questions.length; i++) {
      final s = questions[i].subject;
      final cur = out[s] ?? (correct: 0, total: 0);
      final isCorrect = i < correctFlags.length && correctFlags[i];
      out[s] = (
        correct: cur.correct + (isCorrect ? 1 : 0),
        total: cur.total + 1,
      );
    }
    return out;
  }

  /// 合格ライン換算のコメント。
  ///
  /// 薬剤師国家試験の合格基準（相対基準・総得点のおおむね7割）を目安にした
  /// **このアプリ内での換算**であって、合否の予測ではない。
  static String verdict(double rate) {
    if (rate >= 0.8) return '安全圏の手ごたえです。この調子で分野の穴を埋めましょう。';
    if (rate >= 0.7) return '目安の7割に届いています。取りこぼした分野を重点的に。';
    if (rate >= 0.6) return 'あと一歩。苦手分野を1つ決めて集中的に潰しましょう。';
    return '基礎から固め直す時期です。分野を絞って一問一答から。';
  }

  /// 制限時間つきの残り表示（mm:ss）。
  static String formatRemaining(Duration d) {
    final s = d.isNegative ? Duration.zero : d;
    final mm = s.inMinutes.toString().padLeft(2, '0');
    final ss = (s.inSeconds % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }
}
