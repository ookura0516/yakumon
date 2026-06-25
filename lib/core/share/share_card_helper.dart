import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

/// 共有カードの再利用ヘルパー（横断テンプレート）。
///
/// 画面上に [RepaintBoundary]（[boundaryKey] を付与）で表示したカードを
/// PNG 画像に変換し、share_plus の共有シートで送り出す。
/// SNS 拡散・オーガニック流入の導線を最小コストで足すための共通部品。
///
/// 使い方:
/// 1. 共有したいカードを `RepaintBoundary(key: myKey, child: ...)` で包んで表示
///    （ダイアログ/ボトムシート内が確実）。
/// 2. ボタンで `ShareCardHelper.shareBoundary(myKey, text: '...')` を呼ぶ。
class ShareCardHelper {
  ShareCardHelper._();

  /// [boundaryKey] が指す RepaintBoundary を PNG 化して共有する。
  /// 共有できたら true、対象が見つからない/失敗で false。
  static Future<bool> shareBoundary(
    GlobalKey boundaryKey, {
    String? text,
    String filenamePrefix = 'card',
    double pixelRatio = 3.0,
  }) async {
    final boundary = boundaryKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return false;
    final ui.Image image = await boundary.toImage(pixelRatio: pixelRatio);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return false;
      final bytes = data.buffer.asUint8List();
      final file = await _writeTempPng(bytes, filenamePrefix);
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        text: text,
      );
      return true;
    } finally {
      image.dispose();
    }
  }

  /// 学習サマリ共有用の投稿文を組み立てる（本文＋動的ハッシュタグ）。
  ///
  /// 連続日数のような動的値はタグ（例: `#連続12日`）にも展開し、
  /// SNS 上での到達・検索流入を最大化する。答え（ネタバレ）は含めない。
  static String buildStudySummaryText({
    required String weeklyAccuracyLabel,
    required int streakDays,
    required int totalAnswered,
    int? weeklyAnswered,
  }) {
    final buf = StringBuffer()
      ..writeln('ヤクモンで薬剤師国試対策📚')
      ..writeln('今週の正答率 $weeklyAccuracyLabel'
          '${weeklyAnswered != null ? '（$weeklyAnswered問）' : ''}')
      ..writeln('🔥 $streakDays日連続 / 累計 $totalAnswered問');

    // 動的ハッシュタグ（連続日数を含む）を組み立てる。
    final tags = <String>[
      '#ヤクモン',
      '#薬剤師国試対策',
      '#勉強垢',
      '#薬学生',
    ];
    if (streakDays > 0) tags.add('#連続$streakDays日');
    buf.write(tags.join(' '));
    return buf.toString();
  }

  static Future<File> _writeTempPng(Uint8List bytes, String prefix) async {
    final stamp =
        DateTime.now().toIso8601String().replaceAll(RegExp(r'[:.]'), '-');
    final file = File('${Directory.systemTemp.path}/${prefix}_$stamp.png');
    await file.writeAsBytes(bytes);
    return file;
  }
}
