import 'package:flutter/material.dart';

import '../models/models.dart';

/// セクション見出し。
class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final IconData? icon;
  const SectionHeader(this.title, {super.key, this.trailing, this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: Colors.grey.shade700),
            const SizedBox(width: 6),
          ],
          Text(title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const Spacer(),
          ?trailing,
        ],
      ),
    );
  }
}

/// 正答率を色付きで示す細いバー。
class AccuracyBar extends StatelessWidget {
  final double value; // 0..1
  final Color color;
  final double height;
  const AccuracyBar(
      {super.key, required this.value, required this.color, this.height = 8});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: value.clamp(0, 1),
        minHeight: height,
        backgroundColor: Colors.grey.shade200,
        valueColor: AlwaysStoppedAnimation(color),
      ),
    );
  }
}

/// 分野チップ（色・短縮名）。
class SubjectChip extends StatelessWidget {
  final Subject subject;
  final bool small;
  const SubjectChip(this.subject, {super.key, this.small = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: small ? 8 : 10, vertical: small ? 3 : 5),
      decoration: BoxDecoration(
        color: subject.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(subject.icon, size: small ? 13 : 15, color: subject.color),
          const SizedBox(width: 4),
          Text(
            small ? subject.shortLabel : subject.label,
            style: TextStyle(
              color: subject.color,
              fontWeight: FontWeight.bold,
              fontSize: small ? 11 : 13,
            ),
          ),
        ],
      ),
    );
  }
}

String pct(double v) => '${(v * 100).round()}%';

/// 免責の小さな注記。
class DisclaimerNote extends StatelessWidget {
  final String text;
  const DisclaimerNote(this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.amber.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 16, color: Colors.amber.shade800),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text,
                style:
                    TextStyle(fontSize: 11.5, color: Colors.brown.shade700)),
          ),
        ],
      ),
    );
  }
}
