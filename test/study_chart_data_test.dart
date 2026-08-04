import 'package:flutter_test/flutter_test.dart';
import 'package:ookura_foundation/ookura_foundation.dart';
import 'package:yakumon/data/study_chart_data.dart';

AnswerLog _log(DateTime at, bool correct) => AnswerLog(at, correct);

void main() {
  final now = DateTime(2026, 7, 8);

  group('monthlyAnswerBars', () {
    test('直近6か月・月別回答数・古い→新しい', () {
      final logs = [
        _log(DateTime(2026, 7, 1), true),
        _log(DateTime(2026, 7, 5), false),
        _log(DateTime(2026, 6, 2), true),
        _log(DateTime(2026, 1, 9), true), // 6か月外
      ];
      final bars = monthlyAnswerBars(logs, now, 6);
      expect(bars.length, 6);
      expect(bars.last.label, '7月');
      expect(bars.last.value, 2); // 7月は2回
      expect(bars[bars.length - 2].value, 1); // 6月は1回
      expect(bars.first.label, '2月'); // 6か月前は2月（1月は範囲外）
    });

    test('空ログは全ゼロ', () {
      final bars = monthlyAnswerBars([], now, 6);
      expect(bars.length, 6);
      expect(bars.every((b) => b.value == 0), isTrue);
    });
  });

  group('monthlyAccuracy', () {
    test('記録のある月は正答率・無い月は NaN', () {
      final logs = [
        _log(DateTime(2026, 7, 1), true),
        _log(DateTime(2026, 7, 5), true),
        _log(DateTime(2026, 7, 6), false), // 7月 2/3
      ];
      final pts = monthlyAccuracy(logs, now, 3);
      expect(pts.length, 3);
      expect(pts.last.y, closeTo(2 / 3, 1e-9)); // 7月
      expect(pts.first.y.isNaN, isTrue); // 5月は記録なし
      // x は 0..months-1 の連番
      expect(pts.map((p) => p.x), [0, 1, 2]);
    });
  });

  group('studyDayIntensity', () {
    test('同じ日は回数が積算される', () {
      final logs = [
        _log(DateTime(2026, 7, 8, 9), true),
        _log(DateTime(2026, 7, 8, 20), false), // 同日2回目
        _log(DateTime(2026, 7, 7, 12), true),
      ];
      final m = studyDayIntensity(logs);
      expect(m[const LocalDay(2026, 7, 8)], 2);
      expect(m[const LocalDay(2026, 7, 7)], 1);
      expect(m.length, 2);
    });

    test('空ログは空マップ', () => expect(studyDayIntensity([]), isEmpty));
  });
}
