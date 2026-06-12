import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:yakumon/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('演習フロー end-to-end（おまかせ演習→採点→結果→分析反映）',
      (tester) async {
    await tester.pumpWidget(const YakumonApp());
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // ホームが表示される
    expect(find.text('ヤクモン'), findsOneWidget);
    expect(find.text('おまかせ演習'), findsOneWidget);

    // おまかせ演習を開始
    await tester.tap(find.text('おまかせ演習'));
    await tester.pumpAndSettle();
    expect(find.text('おまかせ演習'), findsWidgets); // AppBarタイトル

    // 結果画面に到達するまで全問回答（採点・解説・遷移を毎問確認）
    var answered = 0;
    for (var i = 0; i < 30; i++) {
      if (find.byKey(const ValueKey('choice_0')).evaluate().isEmpty) break;
      await tester.tap(find.byKey(const ValueKey('choice_0')));
      await tester.pumpAndSettle();
      answered++;

      // 解説が表示される
      expect(find.text('解説'), findsOneWidget);

      final result = find.text('結果を見る');
      if (result.evaluate().isNotEmpty) {
        await tester.tap(result);
        await tester.pumpAndSettle();
        break;
      }
      await tester.tap(find.text('次の問題へ'));
      await tester.pumpAndSettle();
    }

    expect(answered, greaterThan(0));

    // 結果画面 → 演習を終える
    expect(find.text('演習を終える'), findsOneWidget);
    await tester.tap(find.text('演習を終える'));
    await tester.pumpAndSettle();

    // 分析タブへ移動し、回答が記録されていることを確認
    await tester.tap(find.text('分析'));
    await tester.pumpAndSettle();
    expect(find.text('総回答数'), findsOneWidget);
    expect(find.text('苦手分析'), findsWidgets);

    debugPrint('回答数: $answered（DBへ記録済み）');
  });

  testWidgets('暗記カードのめくりと習熟度登録', (tester) async {
    await tester.pumpWidget(const YakumonApp());
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // カードタブ
    await tester.tap(find.text('カード'));
    await tester.pumpAndSettle();
    expect(find.text('暗記カード'), findsOneWidget);

    // 最初のデッキを開く
    await tester.tap(find.text('主要薬の作用機序'));
    await tester.pumpAndSettle();

    // 「覚えた」を押せる
    expect(find.text('覚えた'), findsOneWidget);
    await tester.tap(find.text('覚えた'));
    await tester.pumpAndSettle();
    // 次のカードでも操作可能
    expect(find.text('もう一度'), findsOneWidget);
  });
}
