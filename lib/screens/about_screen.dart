import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme.dart';
import '../widgets/common.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ヤクモンについて')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Column(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [kBrand, kBrandDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Icon(Icons.medication_liquid,
                      color: Colors.white, size: 44),
                ),
                const SizedBox(height: 12),
                const Text('ヤクモン',
                    style:
                        TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                Text('薬剤師国家試験 一問一答トレーナー',
                    style: TextStyle(color: Colors.grey.shade600)),
                const SizedBox(height: 4),
                Text('v1.0.0',
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionHeader('特長', icon: Icons.star_outline),
          _feature(Icons.quiz, '一問一答演習',
              '7分野のオリジナル問題を、選択肢タップですぐに採点。解説付きで理解が深まります。'),
          _feature(Icons.insights, '苦手分野の自動分析',
              '回答はすべて記録され、分野別の正答率をグラフで可視化。弱点がひと目で分かります。'),
          _feature(Icons.replay, '間違えた問題だけ復習',
              '最後に不正解だった問題を自動で抽出。スキマ時間に弱点だけを潰せます。'),
          _feature(Icons.style, 'フラッシュカード',
              '作用機序・薬効分類・構造／化学の要点をカードで暗記。「覚えた／もう一度」で習熟度管理。'),
          _feature(Icons.lock_outline, '完全オフライン',
              '学習データは端末内のみに保存。通信なしでいつでも学べます。'),
          const SizedBox(height: 16),
          const SectionHeader('収録分野', icon: Icons.category_outlined),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final s in Subject.values) SubjectChip(s)],
          ),
          const SizedBox(height: 24),
          const SectionHeader('出典・参考資料', icon: Icons.menu_book_outlined),
          const _SourceItem(
            '薬剤師国家試験出題基準（ブループリント）',
            '厚生労働省',
          ),
          const _SourceItem(
            '医療用医薬品 添付文書・インタビューフォーム',
            '医薬品医療機器総合機構（PMDA）',
          ),
          const _SourceItem(
            '日本薬局方',
            '厚生労働省',
          ),
          const _SourceItem(
            '標準的な薬理学・薬剤学・薬物治療学の教科書に記載された確立された知見',
            '大学薬学教育で用いられる標準教科書',
          ),
          const Padding(
            padding: EdgeInsets.only(top: 4, bottom: 16, left: 2),
            child: Text(
              '各問題の解説は、上記の公的情報および標準的な薬学教科書レベルで'
              '確立された内容に基づいて作成しています。',
              style: TextStyle(fontSize: 12, height: 1.5, color: Colors.grey),
            ),
          ),
          const DisclaimerNote(
            '本アプリは薬剤師国家試験対策の学習用です。収録内容は出題基準に沿って作成した'
            '学習用オリジナル問題であり、公式の過去問題そのものではありません。'
            '記載は一般的・教育的な情報であって、個別の診断・治療・服薬指導など'
            '医療上の助言を提供するものではありません。実際の医療判断は'
            '添付文書および医師・薬剤師等の専門家にご確認ください。'
            '最新の制度・ガイドラインは公式情報をご確認ください。',
          ),
        ],
      ),
    );
  }

  Widget _feature(IconData icon, String title, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: kBrand.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: kBrand, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14.5)),
                const SizedBox(height: 2),
                Text(body,
                    style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: Colors.grey.shade700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 出典・参考資料の1項目（情報源と発行元）。
class _SourceItem extends StatelessWidget {
  final String title;
  final String publisher;
  const _SourceItem(this.title, this.publisher);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.link, size: 16, color: Colors.grey.shade500),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        fontWeight: FontWeight.w600)),
                Text(publisher,
                    style: TextStyle(
                        fontSize: 11.5, color: Colors.grey.shade600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
