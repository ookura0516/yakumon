import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../logic/mock_exam.dart';
import '../providers/study_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'quiz_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _startRecommended(BuildContext context) {
    final p = context.read<StudyProvider>();
    final qs = p.recommendedSession(count: 10);
    if (qs.isEmpty) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => QuizScreen(questions: qs, title: 'おまかせ演習'),
    ));
  }

  void _startReview(BuildContext context) {
    final p = context.read<StudyProvider>();
    final qs = List.of(p.reviewQuestions)..shuffle();
    if (qs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('復習対象はありません。まず演習してみましょう。')),
      );
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => QuizScreen(
          questions: qs.take(20).toList(), title: '復習（間違えた問題）'),
    ));
  }

  Future<void> _startMock(BuildContext context) async {
    final p = context.read<StudyProvider>();
    final choice = await showModalBottomSheet<MockExam>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text('全分野からまんべんなく出題します。時間内に解ききりましょう。'),
          ),
          for (final m in MockExam.presets)
            ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: Text(m.label),
              onTap: () => Navigator.pop(context, m),
            ),
        ]),
      ),
    );
    if (choice == null || !context.mounted) return;
    final qs = MockExam.pick(p.questions, choice.questionCount);
    if (qs.isEmpty) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => QuizScreen(
        questions: qs,
        title: '模試（${choice.questionCount}問）',
        timeLimit: choice.limit,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StudyProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('ヤクモン'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Row(
              children: [
                const Icon(Icons.local_fire_department,
                    color: Colors.orangeAccent, size: 20),
                const SizedBox(width: 2),
                Text('${p.streakDays}日',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _todayCard(context, p),
          const SizedBox(height: 16),
          const SectionHeader('今すぐ学習', icon: Icons.bolt),
          Row(
            children: [
              Expanded(
                child: _quickCard(
                  context,
                  title: 'おまかせ演習',
                  subtitle: '10問ピックアップ',
                  icon: Icons.shuffle,
                  color: kBrand,
                  onTap: () => _startRecommended(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _quickCard(
                  context,
                  title: '復習モード',
                  subtitle: '間違えた ${p.reviewCount} 問',
                  icon: Icons.replay,
                  color: kAccent,
                  badge: p.reviewCount,
                  onTap: () => _startReview(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _quickCard(
            context,
            title: '模試モード',
            subtitle: '全分野から時間制限つきで通し演習',
            icon: Icons.timer,
            color: kBrand,
            onTap: () => _startMock(context),
          ),
          const SizedBox(height: 20),
          const SectionHeader('学習の進み具合', icon: Icons.donut_large),
          _progressCard(p),
          const SizedBox(height: 20),
          SectionHeader('苦手分野',
              icon: Icons.trending_down,
              trailing: Text('正答率の低い順',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600))),
          _weakCard(context, p),
          const SizedBox(height: 16),
          const DisclaimerNote(
            '本アプリの問題は国家試験の出題基準に沿って作成した学習用オリジナル問題です。公式の過去問題そのものではありません。最新の制度・ガイドラインは公式情報をご確認ください。',
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _todayCard(BuildContext context, StudyProvider p) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [kBrand, kBrandDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('今日の学習',
              style: TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('${p.answeredToday}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 40,
                      fontWeight: FontWeight.bold)),
              const SizedBox(width: 4),
              const Padding(
                padding: EdgeInsets.only(bottom: 6),
                child: Text('問 回答',
                    style: TextStyle(color: Colors.white70, fontSize: 14)),
              ),
              const Spacer(),
              _miniStat('連続', '${p.streakDays}日'),
              const SizedBox(width: 16),
              _miniStat('総正答率', pct(p.overallAccuracy)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _quickCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    int badge = 0,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 12),
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 2),
              Text(subtitle,
                  style:
                      TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _progressCard(StudyProvider p) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _progressRow('出題カバー率', p.coverage,
                '${p.distinctAnswered}/${p.totalQuestions} 問', kBrand),
            const SizedBox(height: 14),
            _progressRow('総合正答率', p.overallAccuracy,
                '${p.totalCorrect}/${p.totalAnswered} 正解', Colors.green),
            const SizedBox(height: 14),
            _progressRow(
                'カード習得率',
                p.cards.isEmpty ? 0 : p.masteredCardCount / p.cards.length,
                '${p.masteredCardCount}/${p.cards.length} 枚',
                kAccent),
          ],
        ),
      ),
    );
  }

  Widget _progressRow(String label, double v, String trailing, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600)),
            const Spacer(),
            Text(trailing,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            const SizedBox(width: 8),
            Text(pct(v),
                style:
                    TextStyle(fontWeight: FontWeight.bold, color: color)),
          ],
        ),
        const SizedBox(height: 6),
        AccuracyBar(value: v, color: color),
      ],
    );
  }

  Widget _weakCard(BuildContext context, StudyProvider p) {
    final weak = p.weakSubjects.take(3).toList();
    if (weak.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Icon(Icons.lightbulb_outline, color: Colors.grey.shade500),
              const SizedBox(width: 10),
              Expanded(
                child: Text('演習を始めると、ここに苦手分野が表示されます。',
                    style: TextStyle(color: Colors.grey.shade700)),
              ),
            ],
          ),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            for (final s in weak) ...[
              Row(
                children: [
                  SizedBox(width: 96, child: SubjectChip(s.subject, small: true)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AccuracyBar(value: s.accuracy, color: s.subject.color),
                  ),
                  const SizedBox(width: 10),
                  Text(pct(s.accuracy),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13)),
                ],
              ),
              if (s != weak.last) const Divider(height: 18),
            ],
          ],
        ),
      ),
    );
  }
}
