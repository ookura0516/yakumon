import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/study_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'quiz_screen.dart';

class AnalysisScreen extends StatelessWidget {
  const AnalysisScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StudyProvider>();
    final hasData = p.totalAnswered > 0;
    return Scaffold(
      appBar: AppBar(title: const Text('苦手分析')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _summary(p),
          const SizedBox(height: 20),
          const SectionHeader('分野別 正答率', icon: Icons.bar_chart),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 20, 16, 12),
              child: hasData
                  ? SizedBox(height: 220, child: _BarChart(stats: p.allStats))
                  : _emptyChart(),
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader('分野別の詳細', icon: Icons.list_alt),
          ...p.allStats.map((s) => _detailTile(context, s)),
          if (p.reviewCount > 0) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: kAccent),
              onPressed: () {
                final qs = List.of(p.reviewQuestions)..shuffle();
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => QuizScreen(
                      questions: qs.take(20).toList(),
                      title: '復習（間違えた問題）'),
                ));
              },
              icon: const Icon(Icons.replay),
              label: Text('間違えた ${p.reviewCount} 問を復習する'),
            ),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _summary(StudyProvider p) {
    return Row(
      children: [
        _statBox('総回答数', '${p.totalAnswered}', Icons.edit_note, kBrand),
        const SizedBox(width: 10),
        _statBox('総正答率', pct(p.overallAccuracy), Icons.verified, Colors.green),
        const SizedBox(width: 10),
        _statBox('要復習', '${p.reviewCount}', Icons.flag, kAccent),
      ],
    );
  }

  Widget _statBox(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(value,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text(label,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
          ],
        ),
      ),
    );
  }

  Widget _emptyChart() {
    return SizedBox(
      height: 180,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.insights, size: 40, color: Colors.grey.shade400),
            const SizedBox(height: 10),
            Text('演習するとここに分野別の正答率が表示されます',
                style: TextStyle(color: Colors.grey.shade600)),
          ],
        ),
      ),
    );
  }

  Widget _detailTile(BuildContext context, SubjectStat s) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Icon(s.subject.icon, color: s.subject.color, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.subject.label,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 6),
                  AccuracyBar(
                      value: s.accuracy, color: s.subject.color, height: 6),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(s.hasData ? pct(s.accuracy) : '—',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15)),
                Text('${s.correct}/${s.answered}',
                    style:
                        TextStyle(fontSize: 11, color: Colors.grey.shade600)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BarChart extends StatelessWidget {
  final List<SubjectStat> stats;
  const _BarChart({required this.stats});

  @override
  Widget build(BuildContext context) {
    return BarChart(
      BarChartData(
        maxY: 1,
        minY: 0,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => Colors.black87,
            getTooltipItem: (group, a, rod, b) {
              final s = stats[group.x];
              return BarTooltipItem(
                '${s.subject.shortLabel}\n${s.hasData ? pct(s.accuracy) : "未挑戦"}',
                const TextStyle(color: Colors.white, fontSize: 12),
              );
            },
          ),
        ),
        gridData: FlGridData(
          show: true,
          horizontalInterval: 0.25,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: Colors.grey.shade200, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 0.25,
              reservedSize: 36,
              getTitlesWidget: (v, _) => Text('${(v * 100).round()}%',
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (v, _) {
                final i = v.toInt();
                if (i < 0 || i >= stats.length) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(stats[i].subject.shortLabel,
                      style: const TextStyle(
                          fontSize: 10, fontWeight: FontWeight.bold)),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < stats.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: stats[i].hasData ? stats[i].accuracy : 0,
                  color: stats[i].subject.color,
                  width: 16,
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4)),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: 1,
                    color: Colors.grey.shade100,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
