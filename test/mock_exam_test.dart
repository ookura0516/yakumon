import 'package:flutter_test/flutter_test.dart';
import 'package:yakumon/data/questions.dart';
import 'package:yakumon/logic/mock_exam.dart';
import 'package:yakumon/models/models.dart';

void main() {
  group('pick', () {
    test('指定した問題数を返す', () {
      expect(MockExam.pick(kQuestions, 35, seed: 1).length, 35);
    });

    test('同じ問題は二度出さない', () {
      final picked = MockExam.pick(kQuestions, 35, seed: 2);
      expect(picked.map((q) => q.id).toSet().length, picked.length);
    });

    test('同じシードなら同じセットになる', () {
      final a = MockExam.pick(kQuestions, 21, seed: 7).map((q) => q.id);
      final b = MockExam.pick(kQuestions, 21, seed: 7).map((q) => q.id);
      expect(a, b);
    });

    test('全分野からまんべんなく出る', () {
      final picked = MockExam.pick(kQuestions, 21, seed: 3);
      final subjects = picked.map((q) => q.subject).toSet();
      expect(subjects.length, Subject.values.length);
    });

    test('分野ごとの偏りが小さい（最大と最小の差が2以内）', () {
      final picked = MockExam.pick(kQuestions, 21, seed: 4);
      final counts = <Subject, int>{};
      for (final q in picked) {
        counts[q.subject] = (counts[q.subject] ?? 0) + 1;
      }
      final values = counts.values.toList()..sort();
      expect(values.last - values.first, lessThanOrEqualTo(2));
    });

    test('母数より多く求められても、あるだけ返す', () {
      final picked = MockExam.pick(kQuestions, kQuestions.length + 50, seed: 5);
      expect(picked.length, kQuestions.length);
    });

    test('空・0問は空を返す', () {
      expect(MockExam.pick(const [], 10), isEmpty);
      expect(MockExam.pick(kQuestions, 0), isEmpty);
    });
  });

  group('breakdown', () {
    test('分野ごとに正誤を数える', () {
      final qs = MockExam.pick(kQuestions, 14, seed: 6);
      final flags = List.generate(qs.length, (i) => i.isEven);
      final b = MockExam.breakdown(qs, flags);
      final total = b.values.fold<int>(0, (s, e) => s + e.total);
      final correct = b.values.fold<int>(0, (s, e) => s + e.correct);
      expect(total, qs.length);
      expect(correct, flags.where((e) => e).length);
    });

    test('未解答ぶん（flags が短い）は不正解として数える', () {
      final qs = MockExam.pick(kQuestions, 10, seed: 8);
      final b = MockExam.breakdown(qs, const [true, true]);
      final correct = b.values.fold<int>(0, (s, e) => s + e.correct);
      final total = b.values.fold<int>(0, (s, e) => s + e.total);
      expect(correct, 2);
      expect(total, 10);
    });
  });

  group('verdict / 表示', () {
    test('得点率で文言が変わる', () {
      expect(MockExam.verdict(0.9), isNot(MockExam.verdict(0.5)));
      expect(MockExam.verdict(0.75), contains('7割'));
    });

    test('残り時間は mm:ss', () {
      expect(MockExam.formatRemaining(const Duration(minutes: 9, seconds: 5)),
          '09:05');
      expect(MockExam.formatRemaining(const Duration(seconds: -3)), '00:00');
    });

    test('プリセットは問題数の少ない順に並んでいる', () {
      final counts = MockExam.presets.map((m) => m.questionCount).toList();
      final sorted = [...counts]..sort();
      expect(counts, sorted);
    });
  });
}
