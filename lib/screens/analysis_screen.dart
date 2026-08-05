import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/share/share_card_helper.dart';
import '../logic/wrong_note.dart';
import '../models/models.dart';
import '../providers/study_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'analysis_charts_section.dart';
import 'quiz_screen.dart';

class AnalysisScreen extends StatelessWidget {
  const AnalysisScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StudyProvider>();
    final hasData = p.totalAnswered > 0;
    return Scaffold(
      appBar: AppBar(
        title: const Text('苦手分析'),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share),
            tooltip: '結果を共有',
            onPressed: hasData ? () => _shareSummary(context, p) : null,
          ),
        ],
      ),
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
          if (hasData) ...[
            const SizedBox(height: 20),
            const SectionHeader('振り返り', icon: Icons.timeline),
            const SizedBox(height: 12),
            AnalysisChartsSection(logs: p.answerLogs, now: DateTime.now()),
          ],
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
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _exportWrongNote(context, p),
              icon: const Icon(Icons.ios_share),
              label: const Text('間違いノートを書き出す'),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '分野別に整理して解説つきで書き出します（${WrongNote.summaryLine(p.reviewQuestions)}）',
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  /// 間違いノートをテキストファイルにして共有シートへ渡す。
  ///
  /// 直前期は紙で見直す人が多いので、共有先で印刷・保存できる形にしておく。
  Future<void> _exportWrongNote(BuildContext context, StudyProvider p) async {
    final now = DateTime.now();
    final questions = p.reviewQuestions;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/${WrongNote.fileName(now)}');
      await file.writeAsString(
        WrongNote.buildText(questions, generatedAt: now),
        flush: true,
      );
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'ヤクモン 間違いノート（${WrongNote.summaryLine(questions)}）',
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('書き出しに失敗しました')),
      );
    }
  }

  /// 学習サマリカード（正答率・連続日数・解いた問題数）を画像で共有する。
  /// ネタバレ（答え）は含めない。
  Future<void> _shareSummary(BuildContext context, StudyProvider p) async {
    final boundaryKey = GlobalKey();
    final accuracy = pct(p.overallAccuracy);
    final weeklyAccuracy = pct(p.weeklyAccuracy);
    final weeklyAnswered = p.weeklyAnswered;
    final streak = p.streakDays;
    final answered = p.totalAnswered;
    // 投稿文＋動的ハッシュタグ（#連続NN日 などを含む）を自動生成。
    final shareText = ShareCardHelper.buildStudySummaryText(
      weeklyAccuracyLabel: weeklyAccuracy,
      streakDays: streak,
      totalAnswered: answered,
      weeklyAnswered: weeklyAnswered,
    );

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RepaintBoundary(
                key: boundaryKey,
                child: Container(
                  width: 300,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kBrand, kBrandDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('ヤクモン 学習サマリ',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 18),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Icon(Icons.verified,
                              color: kAccent, size: 34),
                          const SizedBox(width: 6),
                          Text(weeklyAccuracy,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 44,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(width: 6),
                          const Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: Text('今週の\n正答率',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    height: 1.1,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _shareStat('連続', '$streak 日'),
                          const SizedBox(width: 20),
                          _shareStat('累計正答率', accuracy),
                          const SizedBox(width: 20),
                          _shareStat('解答数', '$answered 問'),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text('#ヤクモン',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 11)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('閉じる')),
            FilledButton.icon(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(ctx);
                final ok = await ShareCardHelper.shareBoundary(boundaryKey,
                    text: shareText, filenamePrefix: 'yakumon');
                if (!ctx.mounted) return;
                if (!ok) {
                  messenger.showSnackBar(
                      const SnackBar(content: Text('共有に失敗しました')));
                }
              },
              icon: const Icon(Icons.ios_share, size: 18),
              label: const Text('共有する'),
            ),
          ],
        );
      },
    );
  }

  Widget _shareStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold)),
        Text(label,
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85), fontSize: 11)),
      ],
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
