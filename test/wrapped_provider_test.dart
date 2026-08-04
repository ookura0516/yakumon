// Pure-function unit test for the Wrapped (⑥) data provider.
import 'package:flutter_test/flutter_test.dart';
import 'package:yakumon/models/models.dart';
import 'package:yakumon/rewards/wrapped_provider.dart';

void main() {
  group('YakumonWrappedProvider.collect', () {
    test('returns null when the year has no answers', () {
      final p = YakumonWrappedProvider(answers: [
        StudyAnswer(Subject.basic, true, DateTime(2025, 6, 1)),
      ]);
      expect(p.collect(2026), isNull);
    });

    test('aggregates count, top subjects and grass for the year', () {
      final answers = [
        StudyAnswer(Subject.pharmacology, true, DateTime(2026, 3, 5, 9)),
        StudyAnswer(Subject.pharmacology, false, DateTime(2026, 3, 5, 10)),
        StudyAnswer(Subject.pharmacology, true, DateTime(2026, 4, 2)),
        StudyAnswer(Subject.hygiene, true, DateTime(2026, 4, 2)),
        // Different year — must be excluded.
        StudyAnswer(Subject.law, true, DateTime(2025, 12, 31)),
      ];
      final data = YakumonWrappedProvider(answers: answers).collect(2026)!;

      expect(data.year, 2026);
      expect(data.totalCount, 4);
      expect(data.headline.value, 4);
      // pharmacology (3) ranks above hygiene (1).
      expect(data.top5.first.label, Subject.pharmacology.shortLabel);
      expect(data.top5.first.value, 3);
      // Two distinct active days: 2026-03-05 and 2026-04-02.
      expect(data.grass.length, 2);
    });
  });
}
