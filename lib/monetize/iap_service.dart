import 'package:flutter/foundation.dart';

/// 課金（Pro/広告非表示）の状態を管理する自己完結シングルトン。
///
/// このアプリは完全無料化されたため、課金処理は行わない no-op スタブ。
/// 公開 API は維持しつつ、Pro 状態は常に true（購入済み相当）を返す。
/// ※広告は引き続き表示する方針のため、広告ウィジェット側は isPro を参照しない。
class IapService {
  IapService._();
  static final IapService instance = IapService._();

  /// App Store / Play Console に登録していた商品 ID（互換のため残置）。
  static const String proProductId = 'yakumon_pro';

  /// Pro 状態は常に true（購入済み相当）。
  final ValueNotifier<bool> isPro = ValueNotifier<bool>(true);

  /// 商品情報は扱わない。
  Object? get product => null;

  /// ストアは利用しない。
  bool get available => false;

  Future<void> initialize() async {}

  /// 課金は行わない no-op。
  Future<bool> buyPro() async => false;

  /// 復元は行わない no-op。
  Future<void> restore() async {}

  void dispose() {}
}
