import 'package:flutter/material.dart';

/// 薬剤師国家試験の出題分野（必須・一般の科目区分に準拠）。
enum Subject {
  basic, // 物理・化学・生物
  hygiene, // 衛生
  pharmacology, // 薬理
  pharmaceutics, // 薬剤
  pathology, // 病態・薬物治療
  law, // 法規・制度・倫理
  practice, // 実務
}

extension SubjectX on Subject {
  String get label {
    switch (this) {
      case Subject.basic:
        return '物理・化学・生物';
      case Subject.hygiene:
        return '衛生';
      case Subject.pharmacology:
        return '薬理';
      case Subject.pharmaceutics:
        return '薬剤';
      case Subject.pathology:
        return '病態・薬物治療';
      case Subject.law:
        return '法規・制度・倫理';
      case Subject.practice:
        return '実務';
    }
  }

  /// グラフやチップ用の短い表示名。
  String get shortLabel {
    switch (this) {
      case Subject.basic:
        return '物化生';
      case Subject.hygiene:
        return '衛生';
      case Subject.pharmacology:
        return '薬理';
      case Subject.pharmaceutics:
        return '薬剤';
      case Subject.pathology:
        return '病態';
      case Subject.law:
        return '法規';
      case Subject.practice:
        return '実務';
    }
  }

  /// DB・データ保存に使う安定キー。
  String get key => name;

  Color get color {
    switch (this) {
      case Subject.basic:
        return const Color(0xFF3D6CB9);
      case Subject.hygiene:
        return const Color(0xFF2E9E5B);
      case Subject.pharmacology:
        return const Color(0xFFE0533D);
      case Subject.pharmaceutics:
        return const Color(0xFF8E5BD0);
      case Subject.pathology:
        return const Color(0xFFD08A2E);
      case Subject.law:
        return const Color(0xFF4A6572);
      case Subject.practice:
        return const Color(0xFF0E9C8A);
    }
  }

  IconData get icon {
    switch (this) {
      case Subject.basic:
        return Icons.science_outlined;
      case Subject.hygiene:
        return Icons.eco_outlined;
      case Subject.pharmacology:
        return Icons.medication_outlined;
      case Subject.pharmaceutics:
        return Icons.blender_outlined;
      case Subject.pathology:
        return Icons.healing_outlined;
      case Subject.law:
        return Icons.gavel_outlined;
      case Subject.practice:
        return Icons.local_pharmacy_outlined;
    }
  }
}

Subject subjectFromKey(String key) =>
    Subject.values.firstWhere((s) => s.name == key, orElse: () => Subject.basic);

enum QuestionType {
  trueFalse, // 正誤（○×）
  choice, // 択一
}

/// 1問の演習問題。複数選択肢を持ち、[answerIndex] が正解。
/// 正誤問題は choices = ['正しい', '誤り'] で表現する。
class Question {
  final String id;
  final Subject subject;
  final String topic; // 小分類（例：自律神経系、抗菌薬）
  final QuestionType type;
  final String stem; // 問題文
  final List<String> choices;
  final int answerIndex;
  final String explanation;
  final int difficulty; // 1=易, 2=標準, 3=難

  const Question({
    required this.id,
    required this.subject,
    required this.topic,
    required this.type,
    required this.stem,
    required this.choices,
    required this.answerIndex,
    required this.explanation,
    this.difficulty = 2,
  });

  bool get isTrueFalse => type == QuestionType.trueFalse;
}

/// 暗記カード（薬理作用・分類・構造の特徴など）。
class Flashcard {
  final String id;
  final String deck; // デッキ名（例：主要薬の作用機序）
  final Subject subject;
  final String front; // 表（用語・薬名・問い）
  final String back; // 裏（作用機序・分類・要点）
  final String? hint;

  const Flashcard({
    required this.id,
    required this.deck,
    required this.subject,
    required this.front,
    required this.back,
    this.hint,
  });
}

/// 分野ごとの成績集計（演習画面・分析画面で使用）。
class SubjectStat {
  final Subject subject;
  final int total; // 出題数
  final int answered; // 回答した延べ数
  final int correct; // 正答延べ数

  const SubjectStat({
    required this.subject,
    required this.total,
    required this.answered,
    required this.correct,
  });

  double get accuracy => answered == 0 ? 0 : correct / answered;
  bool get hasData => answered > 0;
}

/// 1回の演習セッションの結果。
class QuizResult {
  final int total;
  final int correct;
  final Subject? subject;
  const QuizResult({required this.total, required this.correct, this.subject});
  double get rate => total == 0 ? 0 : correct / total;
}
