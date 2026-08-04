import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../monetize/ad_service.dart';
import '../logic/mock_exam.dart';
import '../providers/study_provider.dart';
import '../rewards/badge_share.dart';
import '../widgets/common.dart';
import 'mock_result_screen.dart';
import 'quiz_result_screen.dart';

class QuizScreen extends StatefulWidget {
  final List<Question> questions;
  final String title;
  final Subject? subject;

  /// 模試モードの制限時間。null なら従来どおり時間無制限。
  final Duration? timeLimit;

  const QuizScreen({
    super.key,
    required this.questions,
    required this.title,
    this.subject,
    this.timeLimit,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int _index = 0;
  int? _selected;
  bool _answered = false;
  int _correct = 0;

  /// 設問ごとの正誤（模試の分野別内訳に使う）。
  final List<bool> _flags = [];

  Timer? _ticker;
  Duration _remaining = Duration.zero;
  bool _finished = false;

  bool get _isMock => widget.timeLimit != null;

  @override
  void initState() {
    super.initState();
    final limit = widget.timeLimit;
    if (limit == null) return;
    _remaining = limit;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final left = _remaining - const Duration(seconds: 1);
      if (left <= Duration.zero) {
        setState(() => _remaining = Duration.zero);
        _finish(timedOut: true);
        return;
      }
      setState(() => _remaining = left);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// 模試を終了して結果画面へ。時間切れでも同じ経路を通る。
  void _finish({bool timedOut = false}) {
    if (_finished) return;
    _finished = true;
    _ticker?.cancel();
    AdService.instance.maybeShowInterstitial();
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => MockResultScreen(
        questions: widget.questions.take(_flags.length).toList(),
        correctFlags: List.of(_flags),
        answered: _flags.length,
        total: widget.questions.length,
        timedOut: timedOut,
      ),
    ));
  }

  Question get _q => widget.questions[_index];
  bool get _isLast => _index == widget.questions.length - 1;

  Future<void> _choose(int i) async {
    if (_answered) return;
    final correct = i == _q.answerIndex;
    setState(() {
      _selected = i;
      _answered = true;
      if (correct) _correct++;
      _flags.add(correct);
    });
    final study = context.read<StudyProvider>();
    await study.recordAnswer(_q, correct);
    // ④称号: この回答で新たに解除された称号があれば祝う。
    if (!mounted) return;
    final unlocked = study.consumePendingUnlocks();
    if (unlocked.isNotEmpty) {
      await showBadgeUnlockDialog(context, unlocked);
    }
  }

  void _next() {
    if (_isMock && _isLast) {
      _finish();
      return;
    }
    if (_isLast) {
      AdService.instance.maybeShowInterstitial();
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => QuizResultScreen(
          result: QuizResult(
            total: widget.questions.length,
            correct: _correct,
            subject: widget.subject,
          ),
        ),
      ));
      return;
    }
    setState(() {
      _index++;
      _selected = null;
      _answered = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.questions.length;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (_isMock)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  MockExam.formatRemaining(_remaining),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_index + (_answered ? 1 : 0)) / total,
            minHeight: 4,
            backgroundColor: Colors.white24,
            valueColor: const AlwaysStoppedAnimation(Colors.white),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      SubjectChip(_q.subject, small: true),
                      const SizedBox(width: 8),
                      Text(_q.topic,
                          style: TextStyle(
                              color: Colors.grey.shade600, fontSize: 12)),
                      const Spacer(),
                      Text('${_index + 1} / $total',
                          style: TextStyle(
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _q.stem,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w600, height: 1.5),
                  ),
                  const SizedBox(height: 18),
                  ...List.generate(_q.choices.length, (i) => _choiceTile(i)),
                  if (_answered) ...[
                    const SizedBox(height: 16),
                    _explanationCard(),
                  ],
                ],
              ),
            ),
            if (_answered)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: FilledButton(
                  onPressed: _next,
                  child: Text(_isLast ? '結果を見る' : '次の問題へ'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _choiceTile(int i) {
    final isCorrect = i == _q.answerIndex;
    final isSelected = i == _selected;
    Color border = Colors.grey.shade300;
    Color bg = Colors.white;
    Widget? trailing;
    if (_answered) {
      if (isCorrect) {
        border = Colors.green;
        bg = Colors.green.withValues(alpha: 0.08);
        trailing = const Icon(Icons.check_circle, color: Colors.green);
      } else if (isSelected) {
        border = Colors.red;
        bg = Colors.red.withValues(alpha: 0.06);
        trailing = const Icon(Icons.cancel, color: Colors.red);
      }
    }
    final labels = ['ア', 'イ', 'ウ', 'エ', 'オ', 'カ'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        key: ValueKey('choice_$i'),
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _answered ? null : () => _choose(i),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border, width: 1.5),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: Colors.grey.shade100,
                  child: Text(
                    _q.isTrueFalse ? (i == 0 ? '○' : '×') : labels[i],
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(_q.choices[i],
                      style: const TextStyle(fontSize: 15.5, height: 1.4)),
                ),
                ?trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _explanationCard() {
    final correct = _selected == _q.answerIndex;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: (correct ? Colors.green : Colors.red).withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: (correct ? Colors.green : Colors.red)
                .withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(correct ? Icons.check_circle : Icons.cancel,
                  color: correct ? Colors.green : Colors.red, size: 20),
              const SizedBox(width: 6),
              Text(
                correct ? '正解' : '不正解',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: correct ? Colors.green.shade700 : Colors.red.shade700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text('解説',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 4),
          Text(_q.explanation,
              style: const TextStyle(fontSize: 14, height: 1.6)),
        ],
      ),
    );
  }
}
