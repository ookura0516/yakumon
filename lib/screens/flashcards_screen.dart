import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/study_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'flashcard_session_screen.dart';

class FlashcardsScreen extends StatelessWidget {
  const FlashcardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StudyProvider>();
    final decks = p.deckNames;
    return Scaffold(
      appBar: AppBar(title: const Text('暗記カード')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: kAccent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.style, color: kAccent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '表で思い出し、めくって確認。「覚えた／もう一度」で習熟度を管理します。',
                    style: TextStyle(fontSize: 13, color: Colors.brown.shade800),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader('デッキ', icon: Icons.collections_bookmark_outlined),
          for (final deck in decks) _deckTile(context, p, deck),
        ],
      ),
    );
  }

  Widget _deckTile(BuildContext context, StudyProvider p, String deck) {
    final cards = p.cardsOfDeck(deck);
    final mastery = p.deckMastery(deck);
    final subject = cards.first.subject;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => FlashcardSessionScreen(deck: deck),
            ));
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: subject.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(subject.icon, color: subject.color),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(deck,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text('${cards.length}枚',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.grey.shade600)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: AccuracyBar(
                                value: mastery, color: kAccent, height: 6),
                          ),
                          const SizedBox(width: 8),
                          Text('習得 ${pct(mastery)}',
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.bold)),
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
}
