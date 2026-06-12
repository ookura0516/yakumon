import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/study_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';

class FlashcardSessionScreen extends StatefulWidget {
  final String deck;
  const FlashcardSessionScreen({super.key, required this.deck});

  @override
  State<FlashcardSessionScreen> createState() => _FlashcardSessionScreenState();
}

class _FlashcardSessionScreenState extends State<FlashcardSessionScreen>
    with SingleTickerProviderStateMixin {
  late List<Flashcard> _queue;
  int _index = 0;
  int _reviewed = 0;
  int _mastered = 0;
  bool _showBack = false;
  late AnimationController _flip;

  @override
  void initState() {
    super.initState();
    _queue = List.of(context.read<StudyProvider>().cardsOfDeck(widget.deck))
      ..shuffle();
    _flip = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
  }

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_showBack) {
      _flip.reverse();
    } else {
      _flip.forward();
    }
    setState(() => _showBack = !_showBack);
  }

  void _answer({required bool known}) {
    final card = _queue[_index];
    context.read<StudyProvider>().markCard(card, known: known);
    _reviewed++;
    if (known) {
      _mastered++;
    } else {
      _queue.add(card); // もう一度：後ろに回す
    }
    if (_flip.value > 0) _flip.reverse();
    setState(() {
      _showBack = false;
      _index++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final done = _index >= _queue.length;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.deck),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: _queue.isEmpty ? 0 : (_index / _queue.length).clamp(0, 1),
            minHeight: 4,
            backgroundColor: Colors.white24,
            valueColor: const AlwaysStoppedAnimation(Colors.white),
          ),
        ),
      ),
      body: SafeArea(
        child: done ? _doneView() : _cardView(),
      ),
    );
  }

  Widget _cardView() {
    final card = _queue[_index];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              SubjectChip(card.subject, small: true),
              const Spacer(),
              Text('残り ${_queue.length - _index} 枚',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: GestureDetector(
              onTap: _toggle,
              child: AnimatedBuilder(
                animation: _flip,
                builder: (context, _) {
                  final angle = _flip.value * math.pi;
                  final isBack = angle > math.pi / 2;
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0012)
                      ..rotateY(angle),
                    child: isBack
                        ? Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()..rotateY(math.pi),
                            child: _face(card, back: true),
                          )
                        : _face(card, back: false),
                  );
                },
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Text(
            _showBack ? 'タップで表に戻る' : 'タップして答えを見る',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    foregroundColor: Colors.red.shade600,
                    side: BorderSide(color: Colors.red.shade200),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => _answer(known: false),
                  icon: const Icon(Icons.replay),
                  label: const Text('もう一度'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.green,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => _answer(known: true),
                  icon: const Icon(Icons.check),
                  label: const Text('覚えた'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _face(Flashcard card, {required bool back}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: back ? kBrand : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: back ? kBrand : Colors.grey.shade300, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                back ? '答え' : '問題',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                    color: back ? Colors.white70 : Colors.grey.shade500),
              ),
              const SizedBox(height: 20),
              Text(
                back ? card.back : card.front,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: back ? 17 : 22,
                  height: 1.6,
                  fontWeight: back ? FontWeight.w500 : FontWeight.bold,
                  color: back ? Colors.white : Colors.black87,
                ),
              ),
              if (!back && card.hint != null) ...[
                const SizedBox(height: 18),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('ヒント: ${card.hint}',
                      style: TextStyle(
                          fontSize: 13, color: Colors.grey.shade700)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _doneView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.celebration, color: kAccent, size: 64),
            const SizedBox(height: 16),
            const Text('このデッキは完了！',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('$_reviewed 回めくり、$_mastered 枚を「覚えた」に登録しました。',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600)),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('デッキ一覧へ戻る'),
            ),
          ],
        ),
      ),
    );
  }
}
