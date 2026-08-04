// 振り返りグラフ用のデータ整形（純粋関数・テスト対象）。
// ②ookura_charts の値オブジェクトへ回答ログを写す。DB問い合わせはしない。
import 'package:ookura_charts/ookura_charts.dart';
import 'package:ookura_foundation/ookura_foundation.dart';

/// 1回の回答の記録（日時と正誤）。振り返りグラフ用の最小データ。
class AnswerLog {
  final DateTime at;
  final bool correct;
  const AnswerLog(this.at, this.correct);
}

/// 直近 [months] か月の月別回答数（古い→新しい）。BarChart 用。
List<BarDatum> monthlyAnswerBars(
    List<AnswerLog> logs, DateTime now, int months) {
  final bars = <BarDatum>[];
  for (var i = months - 1; i >= 0; i--) {
    final m = DateTime(now.year, now.month - i, 1);
    final count = logs
        .where((l) => l.at.year == m.year && l.at.month == m.month)
        .length;
    bars.add(BarDatum(label: '${m.month}月', value: count.toDouble()));
  }
  return bars;
}

/// 直近 [months] か月の月別正答率。回答のない月は NaN（LineChart で線をとぎれさせる）。
List<DataPoint> monthlyAccuracy(
    List<AnswerLog> logs, DateTime now, int months) {
  final pts = <DataPoint>[];
  for (var i = months - 1; i >= 0; i--) {
    final m = DateTime(now.year, now.month - i, 1);
    final ms = logs
        .where((l) => l.at.year == m.year && l.at.month == m.month)
        .toList();
    final x = (months - 1 - i).toDouble();
    if (ms.isEmpty) {
      pts.add(DataPoint(x, double.nan));
    } else {
      final correct = ms.where((l) => l.correct).length;
      pts.add(DataPoint(x, correct / ms.length));
    }
  }
  return pts;
}

/// 学習日 → その日の回答数（Heatmap の草。強度は 4 でクランプされる）。
Map<LocalDay, int> studyDayIntensity(List<AnswerLog> logs) {
  final map = <LocalDay, int>{};
  for (final l in logs) {
    final d = LocalDay(l.at.year, l.at.month, l.at.day);
    map[d] = (map[d] ?? 0) + 1;
  }
  return map;
}
