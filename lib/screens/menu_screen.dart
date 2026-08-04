import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../db/database_helper.dart';
import '../providers/study_provider.dart';
import '../rewards/rewards_settings_items.dart';
import '../services/db_backup_service.dart';
import '../widgets/common.dart';
import 'about_screen.dart';
import 'package:ookura_compat/ookura_compat.dart';

/// 学習データ（SQLite）のバックアップ。answer_log・card_review は独立テーブル
/// （FKなし）だが、prefs版と同じJSON形で全行をダンプ/復元する。
final _backupService = DbBackupService(
  appId: 'yakumon',
  tables: ['answer_log', 'card_review'],
  openDb: () => DatabaseHelper.instance.database,
);

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StudyProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('メニュー')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const NoticeBanner(),
          const MoreAppsTile(),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  _miniStat('${p.totalQuestions}', '問題'),
                  _miniStat('${p.cards.length}', 'カード'),
                  _miniStat('${p.totalAnswered}', '総回答'),
                  _miniStat('${p.streakDays}', '連続日'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader('ごほうび'),
          const RewardsSection(),
          const SizedBox(height: 16),
          const SectionHeader('アプリ情報'),
          _tile(context, Icons.info_outline, 'ヤクモンについて', () {
            Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const AboutScreen()));
          }),
          _tile(context, Icons.health_and_safety_outlined, '免責事項', () {
            _showDisclaimer(context);
          }),
          _tile(context, Icons.privacy_tip_outlined, 'プライバシーポリシー', () {
            _showPrivacy(context);
          }),
          const SizedBox(height: 16),
          const SectionHeader('データ管理'),
          _tile(
            context,
            Icons.ios_share,
            'バックアップを書き出す',
            () => _exportBackup(context),
          ),
          _tile(
            context,
            Icons.settings_backup_restore,
            'バックアップから復元',
            () => _importBackup(context),
          ),
          _tile(
            context,
            Icons.delete_outline,
            '学習データをリセット',
            () => _confirmReset(context),
            danger: true,
          ),
          const SizedBox(height: 24),
          Center(
            child: Text('ヤクモン v1.0.0',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _miniStat(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text(label,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, IconData icon, String title,
      VoidCallback onTap,
      {bool danger = false}) {
    final color = danger ? Colors.red.shade600 : Colors.black87;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: danger ? Colors.red.shade400 : null),
        title: Text(title, style: TextStyle(color: color)),
        trailing: const Icon(Icons.chevron_right, size: 20),
        onTap: onTap,
      ),
    );
  }

  Future<void> _exportBackup(BuildContext context) async {
    try {
      await _backupService.share();
    } on BackupException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('書き出しに失敗しました')));
      }
    }
  }

  Future<void> _importBackup(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('バックアップから復元'),
        content: const Text(
            '現在の回答履歴・カードの習熟度はバックアップの内容で置き換えられます。よろしいですか？'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('キャンセル')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('復元する')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      if (!context.mounted) return;
      final provider = context.read<StudyProvider>();
      final messenger = ScaffoldMessenger.of(context);
      final result = await _backupService.importViaPicker();
      if (result == null) return;
      await provider.reload();
      messenger.showSnackBar(
          SnackBar(content: Text('バックアップを復元しました（${result.restoredRows} 件）')));
    } on BackupException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('復元に失敗しました')));
      }
    }
  }

  void _confirmReset(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('学習データをリセット'),
        content: const Text(
            'すべての回答履歴・苦手分析・カードの習熟度を削除します。この操作は取り消せません。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('キャンセル')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await context.read<StudyProvider>().resetAll();
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('学習データをリセットしました')),
                );
              }
            },
            child: const Text('リセットする'),
          ),
        ],
      ),
    );
  }

  void _showDisclaimer(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('免責事項'),
        content: const SingleChildScrollView(
          child: Text(
            '本アプリ「ヤクモン」は、薬剤師国家試験の学習を支援する目的で提供する教育用アプリです。\n\n'
            '・収録する問題・解説・暗記カードは、出題基準（ブループリント）に沿って作成した学習用のオリジナル内容であり、公式の過去問題そのものではありません。\n'
            '・内容は標準的な薬学教科書レベルの知見に基づき作成していますが、正確性・完全性・最新性を保証するものではありません。\n'
            '・医療・制度・ガイドラインは改訂されることがあります。実際の臨床判断・試験対策にあたっては、必ず公式の最新情報・成書をご確認ください。\n'
            '・本アプリの利用により生じたいかなる結果についても、開発者は責任を負いません。',
            style: TextStyle(height: 1.6, fontSize: 13),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('閉じる')),
        ],
      ),
    );
  }

  void _showPrivacy(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('プライバシーポリシー'),
        content: const SingleChildScrollView(
          child: Text(
            '本アプリは、学習の記録（回答履歴・カードの習熟度）を、お使いの端末内にのみ保存します。これらの学習データを外部サーバーへ送信したり、開発者・第三者が取得・閲覧したりすることはありません。\n\n'
            '本アプリは Google AdMob による広告を表示します。AdMob は広告配信のため、広告識別子等を取得する場合があります。\n\n'
            '「学習データをリセット」またはアプリのアンインストールにより、端末内に保存された情報はすべて削除されます。',
            style: TextStyle(height: 1.6, fontSize: 13),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('閉じる')),
        ],
      ),
    );
  }
}
