import 'package:flutter/material.dart';
import 'package:ookura_charts/ookura_charts.dart';

import '../data/study_chart_data.dart';

/// 分析画面に差し込む「振り返り」グラフ群（②ookura_charts）。
/// fl_chart の BarChart/LineChart と名前が衝突するため、このファイルは
/// ookura_charts のみを import する（設計上の分離）。
class AnalysisChartsSection extends StatelessWidget {
  const AnalysisChartsSection({
    super.key,
    required this.logs,
    required this.now,
  });

  final List<AnswerLog> logs;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) return const SizedBox.shrink();

    final dayIntensity = studyDayIntensity(logs);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ChartSection(
          title: '月別の学習ペース',
          caption: 'ここ6か月に解いた問題数',
          height: 150,
          child: BarChart(bars: monthlyAnswerBars(logs, now, 6)),
        ),
        const SizedBox(height: 20),
        _ChartSection(
          title: '正答率の推移',
          caption: '月ごとの正答率（回答のない月はとぎれます）',
          height: 150,
          child: LineChart(
            series: [ChartSeries(points: monthlyAccuracy(logs, now, 6))],
            missing: MissingPolicy.gap,
          ),
        ),
        const SizedBox(height: 20),
        _ChartSection(
          title: '学習した日',
          caption: '濃いほどたくさん解いた日',
          child: Heatmap(
            days: dayIntensity.keys.toSet(),
            intensity: dayIntensity,
          ),
        ),
      ],
    );
  }
}

/// グラフ1枚分の見出し＋余白の共通枠。
class _ChartSection extends StatelessWidget {
  const _ChartSection({
    required this.title,
    required this.caption,
    required this.child,
    this.height,
  });
  final String title;
  final String caption;
  final Widget child;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: tt.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(caption,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
        const SizedBox(height: 10),
        height != null ? SizedBox(height: height, child: child) : child,
      ],
    );
  }
}
