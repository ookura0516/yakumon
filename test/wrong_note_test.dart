import 'package:flutter_test/flutter_test.dart';
import 'package:yakumon/logic/wrong_note.dart';
import 'package:yakumon/models/models.dart';

Question _q(String id, Subject subject,
        {String stem = '問題文', int answer = 0, String explanation = '解説'}) =>
    Question(
      id: id,
      subject: subject,
      topic: 'topic',
      type: QuestionType.choice,
      stem: stem,
      choices: const ['選択肢A', '選択肢B', '選択肢C'],
      answerIndex: answer,
      explanation: explanation,
    );

void main() {
  group('groupBySubject', () {
    test('分野ごとに分かれ、分野内はID順', () {
      final qs = [
        _q('ph02', Subject.pharmacology),
        _q('hy01', Subject.hygiene),
        _q('ph01', Subject.pharmacology),
      ];
      final grouped = WrongNote.groupBySubject(qs);
      expect(grouped[Subject.pharmacology]!.map((q) => q.id), ['ph01', 'ph02']);
      expect(grouped[Subject.hygiene]!.single.id, 'hy01');
      expect(grouped[Subject.law], isNull);
    });
  });

  group('buildText', () {
    test('分野の見出しが Subject の定義順で並ぶ', () {
      final text = WrongNote.buildText([
        _q('pr01', Subject.practice),
        _q('ba01', Subject.basic),
      ]);
      expect(text.indexOf(Subject.basic.label),
          lessThan(text.indexOf(Subject.practice.label)));
    });

    test('正解の選択肢に印が付き、答えの行が出る', () {
      final text = WrongNote.buildText([_q('ph01', Subject.pharmacology, answer: 1)]);
      expect(text, contains('○ 2. 選択肢B'));
      expect(text, contains('答え: 2. 選択肢B'));
    });

    test('解説を外すと本文に載らない', () {
      final qs = [_q('ph01', Subject.pharmacology, explanation: 'ここが解説')];
      expect(WrongNote.buildText(qs), contains('ここが解説'));
      expect(WrongNote.buildText(qs, includeExplanation: false),
          isNot(contains('ここが解説')));
    });

    test('空の解説の問題では解説行を出さない', () {
      final text =
          WrongNote.buildText([_q('ph01', Subject.pharmacology, explanation: '  ')]);
      expect(text, isNot(contains('解説:')));
    });

    test('1問もなければその旨を書く', () {
      final text = WrongNote.buildText(const []);
      expect(text, contains('間違えた問題はありません'));
    });

    test('作成日を渡すとゼロ埋めで入る', () {
      final text =
          WrongNote.buildText(const [], generatedAt: DateTime(2026, 8, 5));
      expect(text, contains('作成日: 2026/08/05'));
    });

    test('問題数が見出しに入る', () {
      final text = WrongNote.buildText([
        _q('ph01', Subject.pharmacology),
        _q('ph02', Subject.pharmacology),
      ]);
      expect(text, contains('対象: 2問'));
      expect(text, contains('${Subject.pharmacology.label}（2問）'));
    });
  });

  group('summaryLine', () {
    test('分野の内訳を短縮名で並べる', () {
      final line = WrongNote.summaryLine([
        _q('ph01', Subject.pharmacology),
        _q('ph02', Subject.pharmacology),
        _q('hy01', Subject.hygiene),
      ]);
      expect(line, '3問（衛生1・薬理2）');
    });

    test('空なら専用の文言', () {
      expect(WrongNote.summaryLine(const []), '間違えた問題はありません');
    });
  });

  test('ファイル名は日付つきでゼロ埋め', () {
    expect(WrongNote.fileName(DateTime(2026, 8, 5)),
        'yakumon_machigai_20260805.txt');
  });
}
