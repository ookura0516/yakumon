// Soft-render Google Play screenshots for ヤクモン without a simulator.
//
// Renders the real app screens into 1242x2688 PNGs with proper Japanese text.
// Stats-driven screens (home / analysis) use a seeded StudyProvider subclass
// that overrides the public getters so no sqflite/DB plugin is ever touched.
//
// Run: flutter test test/shots/gen_test.dart  -> PNGs land in test/shots/out/
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'package:yakumon/data/flashcards.dart';
import 'package:yakumon/data/questions.dart';
import 'package:yakumon/models/models.dart';
import 'package:yakumon/providers/study_provider.dart';
import 'package:yakumon/screens/analysis_screen.dart';
import 'package:yakumon/screens/flashcard_session_screen.dart';
import 'package:yakumon/screens/flashcards_screen.dart';
import 'package:yakumon/screens/home_screen.dart';
import 'package:yakumon/screens/quiz_screen.dart';
import 'package:yakumon/theme.dart';

// ── Seeded provider: overrides everything the home / analysis screens read,
//    so the DB is never opened. Questions/cards remain the real static data.
class _SeededProvider extends StudyProvider {
  // Per-subject seeded stats (answered, correct) keyed by subject.
  static const _seed = <Subject, List<int>>{
    Subject.basic: [42, 33],
    Subject.hygiene: [28, 24],
    Subject.pharmacology: [56, 41],
    Subject.pharmaceutics: [31, 19],
    Subject.pathology: [47, 30],
    Subject.law: [22, 20],
    Subject.practice: [18, 9],
  };

  @override
  bool get loading => false;

  @override
  Future<void> recordAnswer(Question q, bool correct) async {}

  @override
  Future<void> markCard(Flashcard card, {required bool known}) async {}

  @override
  int get totalAnswered => _seed.values.fold(0, (a, v) => a + v[0]);
  @override
  int get totalCorrect => _seed.values.fold(0, (a, v) => a + v[1]);
  @override
  double get overallAccuracy =>
      totalAnswered == 0 ? 0 : totalCorrect / totalAnswered;

  @override
  int get distinctAnswered =>
      (totalQuestions * 0.83).round().clamp(0, totalQuestions);
  @override
  double get coverage =>
      totalQuestions == 0 ? 0 : distinctAnswered / totalQuestions;

  @override
  int get answeredToday => 24;
  @override
  int get streakDays => 12;
  @override
  int get weeklyAnswered => 96;
  @override
  double get weeklyAccuracy => 0.79;
  @override
  int get reviewCount => 17;

  @override
  SubjectStat statOf(Subject s) {
    final v = _seed[s]!;
    return SubjectStat(
      subject: s,
      total: questionsOf(s).length,
      answered: v[0],
      correct: v[1],
    );
  }

  @override
  List<SubjectStat> get allStats => Subject.values.map(statOf).toList();

  @override
  List<SubjectStat> get weakSubjects {
    final withData = allStats.where((s) => s.hasData).toList()
      ..sort((a, b) => a.accuracy.compareTo(b.accuracy));
    return withData;
  }

  @override
  int get masteredCardCount => (cards.length * 0.46).round();

  @override
  double deckMastery(String deck) {
    final cs = cardsOfDeck(deck);
    if (cs.isEmpty) return 0;
    // deterministic-ish mastery per deck for varied bars
    final h = deck.hashCode.abs() % 5;
    return (0.35 + h * 0.12).clamp(0, 1);
  }
}

const _fallback = ['AppleEmoji'];

Future<void> _capture(
  WidgetTester tester,
  Widget screen,
  StudyProvider provider,
  String name,
) async {
  final key = GlobalKey();
  tester.view.physicalSize = const Size(414, 896);
  tester.view.devicePixelRatio = 1.0;

  final base = buildTheme();
  const labelStyle = TextStyle(
      fontFamily: 'JP',
      fontFamilyFallback: _fallback,
      fontSize: 16,
      fontWeight: FontWeight.bold);
  final themed = base.copyWith(
    textTheme:
        base.textTheme.apply(fontFamily: 'JP', fontFamilyFallback: _fallback),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kBrand,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        textStyle: labelStyle,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(textStyle: labelStyle),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: labelStyle),
    ),
    chipTheme: base.chipTheme.copyWith(
      labelStyle:
          const TextStyle(fontFamily: 'JP', fontFamilyFallback: _fallback),
    ),
  );

  try {
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ChangeNotifierProvider<StudyProvider>.value(
          value: provider,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: themed,
            home: DefaultTextStyle(
              style: const TextStyle(
                  fontFamily: 'JP', fontFamilyFallback: _fallback),
              child: screen,
            ),
          ),
        ),
      ),
    );
  } catch (_) {}
  tester.takeException();

  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 400));
  tester.takeException();

  final boundary =
      key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  late final Uint8List bytes;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3.0);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    bytes = png!.buffer.asUint8List();
    image.dispose();
  });
  final dir = Directory('test/shots/out')..createSync(recursive: true);
  File('${dir.path}/$name.png').writeAsBytesSync(bytes);
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ja');
    const fonts = {
      'JP': 'test/shots/jp.ttc',
      'MaterialIcons': 'test/shots/micons.otf',
      'AppleEmoji': '/System/Library/Fonts/Apple Color Emoji.ttc',
    };
    for (final fam in fonts.entries) {
      final f = File(fam.value);
      if (!f.existsSync()) continue;
      final bytes = f.readAsBytesSync();
      await (FontLoader(fam.key)
            ..addFont(Future.value(ByteData.view(bytes.buffer))))
          .load();
    }
  });

  testWidgets('01 home', (t) async {
    await _capture(t, const HomeScreen(), _SeededProvider(), '01_home');
  });

  testWidgets('02 quiz', (t) async {
    // First pharmacology question, answered so explanation shows.
    final q = kQuestions.firstWhere((q) => q.id == 'ph01');
    final key = GlobalKey();
    // Use QuizScreen and tap the correct choice to reveal the explanation.
    await _captureQuiz(t, q, key);
  });

  testWidgets('03 flashcards', (t) async {
    await _capture(
        t, const FlashcardsScreen(), _SeededProvider(), '03_flashcards');
  });

  testWidgets('04 analysis', (t) async {
    await _capture(t, const AnalysisScreen(), _SeededProvider(), '04_analysis');
  });

  testWidgets('05 flashcard_deck', (t) async {
    await _captureFlashSession(t);
  });
}

// Quiz: pump QuizScreen with a single question, tap the correct choice so the
// explanation card renders, then capture.
Future<void> _captureQuiz(WidgetTester tester, Question q, GlobalKey _) async {
  final key = GlobalKey();
  tester.view.physicalSize = const Size(414, 896);
  tester.view.devicePixelRatio = 1.0;
  final themed = _themed();
  final provider = _SeededProvider();

  try {
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ChangeNotifierProvider<StudyProvider>.value(
          value: provider,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: themed,
            home: DefaultTextStyle(
              style: const TextStyle(
                  fontFamily: 'JP', fontFamilyFallback: _fallback),
              child: QuizScreen(questions: [q], title: 'おまかせ演習'),
            ),
          ),
        ),
      ),
    );
  } catch (_) {}
  tester.takeException();
  await tester.pump(const Duration(milliseconds: 50));

  // Tap the correct choice to reveal explanation (recordAnswer is a no-op:
  // overridden? No — it hits the DB. So guard it.) We tap and swallow.
  final choice = find.byKey(ValueKey('choice_${q.answerIndex}'));
  if (choice.evaluate().isNotEmpty) {
    await tester.tap(choice, warnIfMissed: false);
  }
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 400));
  tester.takeException();

  final boundary =
      key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  late final Uint8List bytes;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3.0);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    bytes = png!.buffer.asUint8List();
    image.dispose();
  });
  Directory('test/shots/out').createSync(recursive: true);
  File('test/shots/out/02_quiz.png').writeAsBytesSync(bytes);
}

Future<void> _captureFlashSession(WidgetTester tester) async {
  final key = GlobalKey();
  tester.view.physicalSize = const Size(414, 896);
  tester.view.devicePixelRatio = 1.0;
  final themed = _themed();
  final provider = _SeededProvider();
  final deck = kFlashcards.first.deck;

  Widget screen = FlashcardSessionScreen(deck: deck);
  try {
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ChangeNotifierProvider<StudyProvider>.value(
          value: provider,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: themed,
            home: DefaultTextStyle(
              style: const TextStyle(
                  fontFamily: 'JP', fontFamilyFallback: _fallback),
              child: screen,
            ),
          ),
        ),
      ),
    );
  } catch (_) {}
  tester.takeException();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 400));
  tester.takeException();

  final boundary =
      key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  late final Uint8List bytes;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3.0);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    bytes = png!.buffer.asUint8List();
    image.dispose();
  });
  Directory('test/shots/out').createSync(recursive: true);
  File('test/shots/out/05_flashcard.png').writeAsBytesSync(bytes);
}

ThemeData _themed() {
  final base = buildTheme();
  const labelStyle = TextStyle(
      fontFamily: 'JP',
      fontFamilyFallback: _fallback,
      fontSize: 16,
      fontWeight: FontWeight.bold);
  return base.copyWith(
    textTheme:
        base.textTheme.apply(fontFamily: 'JP', fontFamilyFallback: _fallback),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kBrand,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        textStyle: labelStyle,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(textStyle: labelStyle),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: labelStyle),
    ),
    chipTheme: base.chipTheme.copyWith(
      labelStyle:
          const TextStyle(fontFamily: 'JP', fontFamilyFallback: _fallback),
    ),
  );
}

