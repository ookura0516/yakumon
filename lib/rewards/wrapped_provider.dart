// 年間まとめ Wrapped（⑥）のデータ供給 — 端末内の回答記録から WrappedData を
// 組み立てる純ロジック（DB・ネットワーク非依存・テスト対象）。
import 'package:ookura_foundation/ookura_foundation.dart';
import 'package:ookura_wrapped/ookura_wrapped.dart';

import '../models/models.dart';

/// Wrapped / 称号が使う、1回の回答の最小スナップショット（純データ）。
class StudyAnswer {
  final Subject subject;
  final bool correct;
  final DateTime at;
  const StudyAnswer(this.subject, this.correct, this.at);
}

class YakumonWrappedProvider extends WrappedProvider {
  YakumonWrappedProvider({required this.answers});

  final List<StudyAnswer> answers;

  @override
  WrappedData? collect(int year) {
    final yearAnswers =
        answers.where((a) => a.at.year == year).toList(growable: false);
    if (yearAnswers.isEmpty) return null;

    // 分野ごとの回答数（多い順トップ5）。
    final counts = <Subject, int>{};
    for (final a in yearAnswers) {
      counts[a.subject] = (counts[a.subject] ?? 0) + 1;
    }
    final ranked = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top5 = ranked
        .take(5)
        .map((e) => WrappedStat(e.key.shortLabel, e.value))
        .toList(growable: false);

    // 活動日（草）。
    final grass = yearAnswers
        .map((a) => LocalDay(a.at.year, a.at.month, a.at.day))
        .toSet();

    // いちばん学習した月。
    final byMonth = <int, int>{};
    for (final a in yearAnswers) {
      byMonth[a.at.month] = (byMonth[a.at.month] ?? 0) + 1;
    }
    final busiestMonth =
        byMonth.entries.reduce((a, b) => b.value > a.value ? b : a).key;

    // 正答率。
    final correct = yearAnswers.where((a) => a.correct).length;
    final accuracy = (correct / yearAnswers.length * 100).round();

    return WrappedData(
      year: year,
      headline: WrappedStat('といた問題', yearAnswers.length),
      top5: top5,
      grass: grass,
      fact: 'いちばん学習したのは$busiestMonth月。'
          '正答率$accuracy%で実力をみがいた1年。',
      totalCount: yearAnswers.length,
    );
  }
}
