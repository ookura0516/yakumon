// ホームWidget（⑨）— 回答記録後に「連続学習日数・累計回答」を WidgetSnapshot
// として App Group 経由で WidgetKit へ渡す。
//
// iOS WidgetKit 側の雛形は `okr widget scaffold` で別途生成する。ここは Dart 側の
// publish 配線と snapshot 構築のみ。失敗は publisher 側で握られる。
import 'package:ookura_widget/ookura_widget.dart';

import '../providers/study_provider.dart';

const _publisher = WidgetPublisher(appGroupId: 'group.ookura.yakumon');

/// 回答の記録後に呼ぶ。連続学習日数を主表示にする。
Future<void> publishYakumonWidget(StudyProvider provider) async {
  final now = DateTime.now();
  final streak = provider.streakDays;

  final snapshot = WidgetSnapshot(
    headline: '連続学習',
    value: '$streak',
    unit: '日',
    subtitle: '${provider.totalAnswered}問といた',
    progress: (streak / 7).clamp(0.0, 1.0),
    deeplink: 'ookura-yakumon://practice',
    updatedAt: now.toIso8601String(),
  );
  await _publisher.publish(snapshot);
}
