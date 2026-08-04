// 称号（①④）の定義 — ヤクモンの学習イベントに接続した BadgeCondition 群。
//
// イベント/キーの供給元は badge_sync.dart（回答記録時に emit / emitDaily /
// setCoverage を呼ぶ）。ここは純粋な定義のみ（Dart 定数）。
import 'package:ookura_badges/ookura_badges.dart';
import 'package:ookura_foundation/ookura_foundation.dart';

/// 累計回答数イベント（1回答につき +1）。
const String kEventAnswer = 'answer';

/// 回答した「日」イベント（連続学習＝streak の材料。日境界4時）。
const String kEventStudyDay = 'study_day';

/// 正答網羅（done=最新回答が正解の問題数 / total=全問題数）の網羅キー。
const String kCoverageMastered = 'mastered';

/// 分野網羅（done=回答実績のある分野数 / total=7分野）の網羅キー。
const String kCoverageSubjects = 'subjects7';

/// ヤクモンの同梱称号。BadgeModule へ mergeDefinitions で登録する。
const List<Badge> yakumonBadges = [
  // --- 累計回答数（emit 'answer' の count） ---
  Badge(
    id: 'first_answer',
    tier: 1,
    name: LocaleText({'ja': 'はじめの一問', 'en': 'First Answer'}),
    cond: BadgeCondition(type: 'count', event: kEventAnswer, gte: 1),
  ),
  Badge(
    id: 'answer_50',
    tier: 1,
    name: LocaleText({'ja': '五十問クリア', 'en': '50 Answers'}),
    cond: BadgeCondition(type: 'count', event: kEventAnswer, gte: 50),
  ),
  Badge(
    id: 'answer_200',
    tier: 2,
    name: LocaleText({'ja': '二百問の実力', 'en': '200 Answers'}),
    cond: BadgeCondition(type: 'count', event: kEventAnswer, gte: 200),
  ),
  Badge(
    id: 'answer_500',
    tier: 3,
    name: LocaleText({'ja': '五百問の猛者', 'en': '500 Answers'}),
    cond: BadgeCondition(type: 'count', event: kEventAnswer, gte: 500),
  ),
  // --- 連続学習日数（emitDaily → streak） ---
  Badge(
    id: 'streak_3',
    tier: 1,
    name: LocaleText({'ja': '三日坊主脱出', 'en': '3-Day Streak'}),
    cond: BadgeCondition(type: 'streak', event: kEventStudyDay, gte: 3),
  ),
  Badge(
    id: 'streak_7',
    tier: 2,
    name: LocaleText({'ja': '一週間皆勤', 'en': '7-Day Streak'}),
    cond: BadgeCondition(type: 'streak', event: kEventStudyDay, gte: 7),
  ),
  Badge(
    id: 'streak_30',
    tier: 3,
    name: LocaleText({'ja': '一ヶ月完走', 'en': '30-Day Streak'}),
    cond: BadgeCondition(type: 'streak', event: kEventStudyDay, gte: 30),
  ),
  // --- 正答網羅（setCoverage の網羅率） ---
  Badge(
    id: 'mastered_half',
    tier: 2,
    name: LocaleText({'ja': '半分制覇', 'en': 'Half Mastered'}),
    cond: BadgeCondition(type: 'coverage', key: kCoverageMastered, gte: 0.5),
  ),
  Badge(
    id: 'mastered_all',
    tier: 3,
    name: LocaleText({'ja': '全問制覇', 'en': 'All Mastered'}),
    cond: BadgeCondition(type: 'coverage', key: kCoverageMastered, gte: 1.0),
  ),
  // --- 分野網羅 ---
  Badge(
    id: 'subjects_all',
    tier: 2,
    name: LocaleText({'ja': '全分野に挑戦', 'en': 'All Subjects'}),
    cond: BadgeCondition(type: 'coverage', key: kCoverageSubjects, gte: 1.0),
  ),
];

/// ロケール解決した称号名（既定は日本語）。
String badgeName(Badge b, [String locale = 'ja']) =>
    b.name.pick(locale) ?? b.id;
