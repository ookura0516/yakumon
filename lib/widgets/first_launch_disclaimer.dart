import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme.dart';

/// 初回起動時に一度だけ、本アプリが「学習用」であり医療上の助言ではない旨を
/// 明示し、利用者の確認（同意）を得るためのゲート。
///
/// App Store ガイドライン 1.4.1（身体的損害）対応：医療・健康に関する情報を
/// 扱うアプリは、出典の明示と、診断・治療目的ではない旨の注意喚起が求められる。
/// レビュアーが必ず目にする位置（起動直後）で免責を提示する。
class FirstLaunchDisclaimerGate extends StatefulWidget {
  final Widget child;
  const FirstLaunchDisclaimerGate({super.key, required this.child});

  static const _prefsKey = 'disclaimer_ack_v1';

  @override
  State<FirstLaunchDisclaimerGate> createState() =>
      _FirstLaunchDisclaimerGateState();
}

class _FirstLaunchDisclaimerGateState extends State<FirstLaunchDisclaimerGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShow());
  }

  Future<void> _maybeShow() async {
    SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      return; // 取得に失敗しても起動は妨げない。
    }
    final acknowledged =
        prefs.getBool(FirstLaunchDisclaimerGate._prefsKey) ?? false;
    if (acknowledged || !mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _DisclaimerDialog(),
    );
    try {
      await prefs.setBool(FirstLaunchDisclaimerGate._prefsKey, true);
    } catch (_) {
      // 保存に失敗しても次回再表示されるだけで実害はない。
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _DisclaimerDialog extends StatelessWidget {
  const _DisclaimerDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(
        Icons.health_and_safety_outlined,
        color: kBrand,
        size: 32,
      ),
      title: const Text('はじめにお読みください'),
      content: const SingleChildScrollView(
        child: Text(
          '本アプリ「ヤクモン」は、薬剤師国家試験の合格を目指すための'
          '学習・試験対策アプリです。\n\n'
          '・収録する問題・解説・暗記カードは、薬剤師国家試験出題基準'
          '（ブループリント／厚生労働省）に沿って作成した学習用の'
          'オリジナル内容です。\n'
          '・内容は日本薬局方、医薬品の添付文書・インタビューフォーム'
          '（PMDA）、および標準的な薬学教科書レベルで確立された知見に'
          '基づいて作成しています。\n'
          '・本アプリは一般的・教育的な情報を提供するものであり、'
          '個別の診断・治療・服薬指導など医療上の助言を提供するもの'
          'ではありません。診断・治療・調剤の判断には使用しないで'
          'ください。\n'
          '・実際の医療判断にあたっては、必ず最新の添付文書・公式情報を'
          '確認し、医師・薬剤師等の専門家にご相談ください。\n\n'
          '上記をご理解のうえご利用ください。',
          style: TextStyle(height: 1.6, fontSize: 13),
        ),
      ),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('理解しました'),
        ),
      ],
    );
  }
}
