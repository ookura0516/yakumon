import 'package:flutter_test/flutter_test.dart';

import 'package:yakumon/data/flashcards.dart';
import 'package:yakumon/data/questions.dart';
import 'package:yakumon/models/models.dart';
import 'package:yakumon/providers/study_provider.dart';

void main() {
  group('問題バンクの整合性', () {
    test('問題IDが一意である', () {
      final ids = kQuestions.map((q) => q.id).toList();
      expect(ids.toSet().length, ids.length, reason: 'IDの重複があります');
    });

    test('正解インデックスが選択肢の範囲内', () {
      for (final q in kQuestions) {
        expect(q.choices.length, greaterThanOrEqualTo(2),
            reason: '${q.id}: 選択肢が少なすぎます');
        expect(q.answerIndex, inInclusiveRange(0, q.choices.length - 1),
            reason: '${q.id}: answerIndex が範囲外です');
      }
    });

    test('正誤問題は選択肢が2つ', () {
      for (final q in kQuestions.where((q) => q.isTrueFalse)) {
        expect(q.choices.length, 2, reason: '${q.id}: 正誤問題の選択肢が2つでない');
      }
    });

    test('問題文・解説が空でない', () {
      for (final q in kQuestions) {
        expect(q.stem.trim(), isNotEmpty, reason: '${q.id}: 問題文が空');
        expect(q.explanation.trim(), isNotEmpty, reason: '${q.id}: 解説が空');
      }
    });

    test('7分野すべてに問題が存在する', () {
      for (final s in Subject.values) {
        expect(kQuestions.any((q) => q.subject == s), isTrue,
            reason: '${s.label} に問題がありません');
      }
    });
  });

  group('暗記カードの整合性', () {
    test('カードIDが一意である', () {
      final ids = kFlashcards.map((c) => c.id).toList();
      expect(ids.toSet().length, ids.length);
    });

    test('表・裏が空でない', () {
      for (final c in kFlashcards) {
        expect(c.front.trim(), isNotEmpty, reason: '${c.id}: 表が空');
        expect(c.back.trim(), isNotEmpty, reason: '${c.id}: 裏が空');
      }
    });
  });

  group('出題セッションのロジック（DB非依存）', () {
    test('問題数の上限が守られる', () {
      final p = StudyProvider();
      final session = p.buildSession(count: 5);
      expect(session.length, 5);
    });

    test('count=0 で全問返る', () {
      final p = StudyProvider();
      final session = p.buildSession(count: 0);
      expect(session.length, kQuestions.length);
    });

    test('分野指定でその分野のみ返る', () {
      final p = StudyProvider();
      final session = p.buildSession(subject: Subject.pharmacology, count: 0);
      expect(session.every((q) => q.subject == Subject.pharmacology), isTrue);
    });

    test('初期状態では復習対象が空', () {
      final p = StudyProvider();
      expect(p.reviewQuestions, isEmpty);
      expect(p.weakSubjects, isEmpty);
    });

    test('未回答フィルタは初期状態で全問対象', () {
      final p = StudyProvider();
      final session = p.buildSession(count: 0, filter: QuizFilter.unanswered);
      expect(session.length, kQuestions.length);
    });
  });
}
