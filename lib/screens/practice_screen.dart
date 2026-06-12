import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/study_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'quiz_screen.dart';

class PracticeScreen extends StatelessWidget {
  const PracticeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StudyProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('演習')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Material(
            color: kBrand,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _openConfig(context, null),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    const Icon(Icons.all_inclusive, color: Colors.white, size: 28),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('全分野からまとめて演習',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold)),
                          Text('${p.totalQuestions}問から出題',
                              style: const TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: Colors.white),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader('分野を選んで演習', icon: Icons.category_outlined),
          for (final s in Subject.values) _subjectTile(context, p, s),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _subjectTile(BuildContext context, StudyProvider p, Subject s) {
    final stat = p.statOf(s);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openConfig(context, s),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: s.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(s.icon, color: s.color),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.label,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text('${stat.total}問',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.grey.shade600)),
                          const SizedBox(width: 12),
                          if (stat.hasData) ...[
                            Expanded(
                              child: AccuracyBar(
                                  value: stat.accuracy, color: s.color, height: 6),
                            ),
                            const SizedBox(width: 8),
                            Text('正答率 ${pct(stat.accuracy)}',
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.bold)),
                          ] else
                            Text('未挑戦',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey.shade500)),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openConfig(BuildContext context, Subject? subject) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _ConfigSheet(subject: subject),
    );
  }
}

class _ConfigSheet extends StatefulWidget {
  final Subject? subject;
  const _ConfigSheet({this.subject});

  @override
  State<_ConfigSheet> createState() => _ConfigSheetState();
}

class _ConfigSheetState extends State<_ConfigSheet> {
  int _count = 10;
  QuizFilter _filter = QuizFilter.all;

  @override
  Widget build(BuildContext context) {
    final p = context.read<StudyProvider>();
    final title = widget.subject?.label ?? '全分野';
    // 選択中の条件で出題可能数を試算
    final preview = p.buildSession(
        subject: widget.subject, count: 0, filter: _filter);
    final available = preview.length;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (widget.subject != null)
                SubjectChip(widget.subject!)
              else
                const Text('全分野',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 20),
          const Text('出題範囲',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              _filterChip('すべて', QuizFilter.all),
              _filterChip('未回答のみ', QuizFilter.unanswered),
              _filterChip('間違えた問題', QuizFilter.wrong),
            ],
          ),
          const SizedBox(height: 20),
          const Text('問題数',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              _countChip(5),
              _countChip(10),
              _countChip(20),
              _countChip(0), // 全部
            ],
          ),
          const SizedBox(height: 20),
          Text('この条件で出題できる問題: $available 問',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: available == 0
                ? null
                : () {
                    final qs = p.buildSession(
                        subject: widget.subject,
                        count: _count,
                        filter: _filter);
                    Navigator.of(context).pop();
                    Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => QuizScreen(
                        questions: qs,
                        title: title,
                        subject: widget.subject,
                      ),
                    ));
                  },
            icon: const Icon(Icons.play_arrow),
            label: Text(available == 0 ? '対象の問題がありません' : '演習を始める'),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, QuizFilter f) {
    final sel = _filter == f;
    return ChoiceChip(
      label: Text(label),
      selected: sel,
      onSelected: (_) => setState(() => _filter = f),
      selectedColor: kBrand.withValues(alpha: 0.15),
      labelStyle: TextStyle(
          color: sel ? kBrand : Colors.black87,
          fontWeight: sel ? FontWeight.bold : FontWeight.normal),
    );
  }

  Widget _countChip(int c) {
    final sel = _count == c;
    return ChoiceChip(
      label: Text(c == 0 ? '全部' : '$c問'),
      selected: sel,
      onSelected: (_) => setState(() => _count = c),
      selectedColor: kBrand.withValues(alpha: 0.15),
      labelStyle: TextStyle(
          color: sel ? kBrand : Colors.black87,
          fontWeight: sel ? FontWeight.bold : FontWeight.normal),
    );
  }
}
