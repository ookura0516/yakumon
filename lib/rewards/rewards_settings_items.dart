// ヤクモン — 横断施策のメニュー導線: 称号(④)・今年のまとめ(⑥)・アプリロック(⑧)。
// 既存UIを触らずここに隔離し、MenuScreen から差し込む。
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ookura_applock/ookura_applock.dart';
import 'package:ookura_compat/ookura_compat.dart';
import 'package:ookura_sharecard/ookura_sharecard.dart';
import 'package:ookura_wrapped/ookura_wrapped.dart';

import '../providers/study_provider.dart';
import 'badges_screen.dart';
import 'wrapped_provider.dart';

/// 横断施策のタイル群（表示順）。設定/メニューのリストに差し込む。
class RewardsSection extends StatelessWidget {
  const RewardsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        _BadgesTile(), // ④称号
        _WrappedTile(), // ⑥今年のまとめ
        _AppLockTile(), // ⑧アプリロック
      ],
    );
  }
}

/// ④称号一覧への導線。
class _BadgesTile extends StatelessWidget {
  const _BadgesTile();

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const Icon(Icons.emoji_events_outlined),
        title: const Text('称号'),
        subtitle: const Text('学習を重ねて称号を集める'),
        trailing: const Icon(Icons.chevron_right, size: 20),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const BadgesScreen()),
        ),
      ),
    );
  }
}

/// ⑥今年のまとめ（Wrapped）。flag ゲート＋データ僅少ガードで表示可否を判定。
class _WrappedTile extends StatelessWidget {
  const _WrappedTile();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StudyProvider>();
    final year = DateTime.now().year;
    final module = WrappedModule(
      provider: YakumonWrappedProvider(answers: provider.studyAnswers),
      isEnabled: (y) =>
          OokuraCore.instance.flag('wrapped_$y', defaultValue: true),
      year: year,
      stampFor: (i) =>
          'wrapped_${year}_${i}_${DateTime.now().microsecondsSinceEpoch}',
    );
    if (!module.shouldShowEntry) return const SizedBox.shrink();

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const Icon(Icons.celebration_outlined),
        title: Text('$year年のまとめ'),
        subtitle: const Text('今年の学習をふりかえる'),
        trailing: const Icon(Icons.chevron_right, size: 20),
        onTap: () => module.open(
          context,
          ShareCardTheme.fromColorScheme(Theme.of(context).colorScheme),
          const CardFooter(appName: 'ヤクモン', hashtag: '#ヤクモン'),
        ),
      ),
    );
  }
}

/// ⑧アプリロック（PIN＋生体）のトグル。
class _AppLockTile extends StatelessWidget {
  const _AppLockTile();

  @override
  Widget build(BuildContext context) {
    final controller = AppLockModule.instance?.controller;
    if (controller == null) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => SwitchListTile(
          secondary: const Icon(Icons.lock_outline),
          title: const Text('アプリロック'),
          subtitle: const Text('起動・復帰時に PIN / 生体認証で保護'),
          value: controller.isEnabled,
          onChanged: (on) async {
            if (on) {
              final pin = await _promptPin(context);
              if (pin != null && PinHasher.isValidPin(pin)) {
                await controller.setPin(pin);
              }
            } else {
              await controller.disableLock();
            }
          },
        ),
      ),
    );
  }

  Future<String?> _promptPin(BuildContext context) async {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新しいPIN（4〜6桁）'),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 6,
          decoration: const InputDecoration(hintText: 'PIN'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('キャンセル')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text),
              child: const Text('設定')),
        ],
      ),
    );
  }
}
