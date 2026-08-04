// 称号（①④）と実データの配線 — 回答記録時に emit / emitDaily / setCoverage を
// 呼び、その場で新規解除された Badge を差分検出して返す。
//
// BadgeModule は boot.dart で onUnlock 無しに登録済みのため、コールバックに頼らず
// 解除済み ID の前後差分で新規解除を拾う（表示・シェア導線はアプリ側で出す）。
import 'package:ookura_badges/ookura_badges.dart';

import '../models/models.dart';
import '../providers/study_provider.dart';
import 'badge_defs.dart';

/// 起動後に一度だけ呼ぶ。同梱称号を BadgeModule へ登録する。
void registerYakumonBadges() {
  BadgeModule.instance.mergeDefinitions(yakumonBadges);
}

/// 学習状態を称号エンジンへ同期し、この操作で新規解除された称号を返す（無ければ空）。
///
/// [markTodayStudy] が true のとき、今日を学習日として emitDaily する
/// （回答直後や、今日すでに回答がある起動時に true）。
List<Badge> syncBadges(
  StudyProvider provider, {
  required bool markTodayStudy,
}) {
  final module = BadgeModule.instance;
  final before = module.unlocked().map((b) => b.id).toSet();

  // 累計回答数は絶対値で突き合わせ（バックアップ復元などにも耐える）。
  final have = module.stats.count(kEventAnswer);
  final want = provider.totalAnswered;
  if (want > have) module.emit(kEventAnswer, by: want - have);

  // 学習した「日」（連続学習の材料）。
  if (markTodayStudy) module.emitDaily(kEventStudyDay);

  // 網羅系（絶対値・冪等）。
  module.setCoverage(
    kCoverageMastered,
    done: provider.masteredQuestionCount,
    total: provider.totalQuestions,
  );
  module.setCoverage(
    kCoverageSubjects,
    done: provider.subjectsWithDataCount,
    total: Subject.values.length,
  );

  return module
      .unlocked()
      .where((b) => !before.contains(b.id))
      .toList(growable: false);
}
