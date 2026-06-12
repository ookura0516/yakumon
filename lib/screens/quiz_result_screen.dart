import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme.dart';
import '../widgets/common.dart';

class QuizResultScreen extends StatelessWidget {
  final QuizResult result;
  const QuizResultScreen({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final rate = result.rate;
    final message = rate >= 0.8
        ? 'すばらしい！この調子です'
        : rate >= 0.6
            ? 'もう一歩。間違えた問題を復習しましょう'
            : '基礎から固めていきましょう';
    final color = rate >= 0.8
        ? Colors.green
        : rate >= 0.6
            ? kAccent
            : Colors.redAccent;

    return Scaffold(
      appBar: AppBar(
        title: const Text('演習結果'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Spacer(),
              SizedBox(
                width: 180,
                height: 180,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 180,
                      height: 180,
                      child: CircularProgressIndicator(
                        value: rate,
                        strokeWidth: 14,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: AlwaysStoppedAnimation(color),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(pct(rate),
                            style: const TextStyle(
                                fontSize: 40, fontWeight: FontWeight.bold)),
                        Text('${result.correct} / ${result.total} 問正解',
                            style: TextStyle(color: Colors.grey.shade600)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold)),
              if (result.subject != null) ...[
                const SizedBox(height: 12),
                SubjectChip(result.subject!),
              ],
              const Spacer(),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.check),
                label: const Text('演習を終える'),
              ),
              const SizedBox(height: 10),
              Text(
                '回答は自動で記録され、苦手分析・復習に反映されます',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
