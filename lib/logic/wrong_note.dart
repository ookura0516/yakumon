import '../models/models.dart';

/// 間違いノート（不正解だった問題を解説つきで書き出す）。
///
/// 国試直前は紙で見直す人が多いので、アプリの中身を持ち出せる形にする。
/// 整形はすべて純粋関数にして、共有・印刷どちらからも同じ本文を使う。
class WrongNote {
  const WrongNote._();

  /// 分野ごとにまとめた見出しつきの本文を作る。
  ///
  /// [questions] は不正解だった問題。並びは分野の定義順→問題IDの順に整える
  /// （出題順のままだと同じ分野が飛び飛びになって見直しづらい）。
  static String buildText(
    List<Question> questions, {
    DateTime? generatedAt,
    bool includeExplanation = true,
  }) {
    final buf = StringBuffer();
    buf.writeln('ヤクモン 間違いノート');
    final at = generatedAt;
    if (at != null) {
      buf.writeln(
          '作成日: ${at.year}/${at.month.toString().padLeft(2, '0')}/${at.day.toString().padLeft(2, '0')}');
    }
    buf.writeln('対象: ${questions.length}問');
    buf.writeln();

    if (questions.isEmpty) {
      buf.writeln('間違えた問題はありません。');
      return buf.toString();
    }

    for (final subject in Subject.values) {
      final inSubject = groupBySubject(questions)[subject] ?? const [];
      if (inSubject.isEmpty) continue;
      buf.writeln('■ ${subject.label}（${inSubject.length}問）');
      buf.writeln();
      for (var i = 0; i < inSubject.length; i++) {
        final q = inSubject[i];
        buf.writeln('${i + 1}. ${q.stem}');
        for (var k = 0; k < q.choices.length; k++) {
          final mark = k == q.answerIndex ? '○' : '  ';
          buf.writeln('   $mark ${_choiceLabel(k)} ${q.choices[k]}');
        }
        buf.writeln('   答え: ${_choiceLabel(q.answerIndex)} '
            '${q.choices[q.answerIndex]}');
        if (includeExplanation && q.explanation.trim().isNotEmpty) {
          buf.writeln('   解説: ${q.explanation}');
        }
        buf.writeln();
      }
    }

    buf.writeln('— 出題はヤクモンのオリジナル問題です。');
    return buf.toString();
  }

  /// 分野ごとに分けた問題。分野内は問題ID順で安定させる。
  static Map<Subject, List<Question>> groupBySubject(List<Question> questions) {
    final map = <Subject, List<Question>>{};
    for (final q in questions) {
      (map[q.subject] ??= []).add(q);
    }
    for (final list in map.values) {
      list.sort((a, b) => a.id.compareTo(b.id));
    }
    return map;
  }

  /// 書き出しの1行サマリ（共有時のテキストに添える）。
  static String summaryLine(List<Question> questions) {
    if (questions.isEmpty) return '間違えた問題はありません';
    final bySubject = groupBySubject(questions);
    final parts = Subject.values
        .where((s) => (bySubject[s]?.isNotEmpty ?? false))
        .map((s) => '${s.shortLabel}${bySubject[s]!.length}')
        .join('・');
    return '${questions.length}問（$parts）';
  }

  /// 保存するファイル名。日付を入れて上書きを避ける。
  static String fileName(DateTime at) =>
      'yakumon_machigai_${at.year}${at.month.toString().padLeft(2, '0')}'
      '${at.day.toString().padLeft(2, '0')}.txt';

  static String _choiceLabel(int index) {
    // 正誤問題（2択）はア・イでは読みにくいので数字にする。
    const marks = ['1', '2', '3', '4', '5', '6'];
    return index < marks.length ? '${marks[index]}.' : '-';
  }
}
