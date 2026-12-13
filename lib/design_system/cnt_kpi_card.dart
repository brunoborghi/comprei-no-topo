import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'cnt_micro_charts.dart';
import 'cnt_section_card.dart';

class CntKpiCard extends StatelessWidget {
  final String title, value;
  final String? sub;
  final IconData icon;
  final Color color;
  final List<double> spark;
  final String Function(int, double)? sparkLabel;
  final double? progress;
  final int subLines;

  const CntKpiCard({
    super.key,
    required this.title,
    required this.value,
    this.sub,
    required this.icon,
    required this.color,
    this.spark = const [],
    this.sparkLabel,
    this.progress,
    this.subLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.cnt;
    final tone = t.tone(color);
    return CntSectionCard(
      accent: tone,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: SizedBox(
        height: 136,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: tone.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 15, color: tone),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: t.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: numStyle(context, size: 19, w: FontWeight.w800),
              ),
            ),
            if (sub != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  sub!,
                  maxLines: subLines,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: t.textSecondary,
                    fontFeatures: tnum,
                  ),
                ),
              ),
            const Spacer(),
            if (progress != null) ...[
              ProgressBar(value: progress!, color: tone, height: 6),
              const SizedBox(height: 4),
            ],
            if (spark.length > 1)
              Sparkline(
                spark,
                color: tone,
                height: progress != null ? 22 : 34,
                label: sparkLabel,
              ),
          ],
        ),
      ),
    );
  }
}
