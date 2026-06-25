import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../monetize/banner_ad_widget.dart';
import '../providers/study_provider.dart';
import '../widgets/first_launch_disclaimer.dart';
import 'analysis_screen.dart';
import 'flashcards_screen.dart';
import 'home_screen.dart';
import 'menu_screen.dart';
import 'practice_screen.dart';

class RootScaffold extends StatefulWidget {
  const RootScaffold({super.key});

  @override
  State<RootScaffold> createState() => _RootScaffoldState();
}

class _RootScaffoldState extends State<RootScaffold> {
  int _index = 0;

  final _pages = const [
    HomeScreen(),
    PracticeScreen(),
    FlashcardsScreen(),
    AnalysisScreen(),
    MenuScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final loading = context.select<StudyProvider, bool>((p) => p.loading);
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return FirstLaunchDisclaimerGate(
      child: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: IndexedStack(index: _index, children: _pages),
            ),
            const BannerAdWidget(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'ホーム',
            ),
            NavigationDestination(
              icon: Icon(Icons.quiz_outlined),
              selectedIcon: Icon(Icons.quiz),
              label: '演習',
            ),
            NavigationDestination(
              icon: Icon(Icons.style_outlined),
              selectedIcon: Icon(Icons.style),
              label: 'カード',
            ),
            NavigationDestination(
              icon: Icon(Icons.insights_outlined),
              selectedIcon: Icon(Icons.insights),
              label: '分析',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu),
              selectedIcon: Icon(Icons.menu),
              label: 'メニュー',
            ),
          ],
        ),
      ),
    );
  }
}
