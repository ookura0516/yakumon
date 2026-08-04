import 'package:flutter/material.dart';

import '../logic/mock_exam.dart';
import '../models/models.dart';
import '../widgets/common.dart';

/// 模試の結果。総合点に加えて、分野別の内訳を出すのが本試験対策の要点。
class MockResultScreen extends StatelessWidget {
  const MockResultScreen({
    super.key,
    required this.questions,
    required this.correctFlags,
    required this.answered,
    required this.total,
    this.timedOut = false,
  });

  /// 解答した設問（未解答分は含まない）。
  final List<Question> questions;
  final List<bool> correctFlags;

  /// 解答できた数。
  final int answered;

  /// 出題数。
  final int total;

  final bool timedOut;

  int get correct => correctFlags.where((e) => e).length;

  /// 未解答は不正解として、出題数に対する得点率で見る（本試験と同じ扱い）。
  double get rate => total == 0 ? 0 : correct / total;

  @override
  Widget build(BuildContext context) {
    final breakdown = MockExam.breakdown(questions, correctFlags);
    final pct = (rate * 100).round();

    return Scaffold(
      appBar: AppBar(title: const Text('模試の結果')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          if (timedOut)
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Text('時間切れです。残りは未解答として集計しました。'),
              ),
            ),
          const SizedBox(height: 8),
          Center(
            child: Column(children: [
              Text('$pct%',
                  style: const TextStyle(
                      fontSize: 48, fontWeight: FontWeight.bold)),
              Text('$correct / $total 問正解（解答 $answered 問）'),
            ]),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(MockExam.verdict(rate),
                  style: const TextStyle(height: 1.5)),
            ),
          ),
          const SizedBox(height: 20),
          Text('分野別の内訳',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final s in Subject.values)
            if (breakdown[s] case final b?) _row(context, s, b),
          const SizedBox(height: 20),
          Text(
            '※ 合格ライン換算はこのアプリ内の目安（総得点のおおむね7割）です。'
            '実際の合格基準は相対基準で、年によって変わります。',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).popUntil((r) => r.isFirst),
            child: const Text('ホームに戻る'),
          ),
        ],
      ),
    );
  }

  Widget _row(
      BuildContext context, Subject s, ({int correct, int total}) b) {
    final ratio = b.total == 0 ? 0.0 : b.correct / b.total;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          SubjectChip(s, small: true),
          const Spacer(),
          Text('${b.correct} / ${b.total}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(value: ratio, minHeight: 6),
        ),
      ]),
    );
  }
}
