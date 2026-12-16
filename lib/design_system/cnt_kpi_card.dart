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
  final Widget? details;
  final bool featured;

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
    this.details,
    this.featured = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.cnt;
    final tone = t.tone(color);
    return CntSectionCard(
      accent: tone,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, color: tone, size: 20),
              const SizedBox(width: CntTheme.iconGap),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: TextStyle(
                      color: t.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: CntTheme.iconGap),
          Text(
            value,
            style: numStyle(
              context,
              size: featured ? 26 : 19,
              w: featured ? FontWeight.w700 : FontWeight.w800,
            ),
          ),
          if (sub != null)
            Text(
              sub!,
              maxLines: subLines > 1 ? subLines : null,
              style: TextStyle(color: t.textSecondary, fontFeatures: tnum),
            ),
          ?details,
          if (progress != null) ...[
            const SizedBox(height: CntTheme.sectionGap),
            ProgressBar(value: progress!, color: tone, height: 6),
          ],
          if (spark.length > 1) ...[
            const SizedBox(height: CntTheme.sectionGap),
            Sparkline(
              spark,
              color: tone,
              height: CntTheme.touchTarget,
              label: sparkLabel,
            ),
          ],
        ],
      ),
    );
  }
}
