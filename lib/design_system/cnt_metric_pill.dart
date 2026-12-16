import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../theme.dart';

enum CntPillKind {
  neutral,
  positive,
  negative,
  warning,
  variation,
  rentability,
  reference,
}

/// Pílula do design system. Variação é contorno; rentabilidade é preenchida com barra.
class CntMetricPill extends StatelessWidget {
  final CntPillKind kind;
  final String? text;
  final double? value;
  final int decimals;
  final Color? color;
  final bool filled;
  final IconData? icon;
  final double fontSize;
  final bool fullLabel;
  final bool onBrandField;
  final String? complement;

  const CntMetricPill.neutral(
    this.text, {
    super.key,
    this.color,
    this.filled = false,
    this.icon,
    this.fontSize = 11.5,
  }) : kind = CntPillKind.neutral,
       value = null,
       decimals = 1,
       fullLabel = true,
       onBrandField = false,
       complement = null;

  const CntMetricPill.variation(
    this.value, {
    super.key,
    this.decimals = 1,
    this.fullLabel = false,
    this.onBrandField = false,
    this.fontSize = 11.5,
  }) : kind = CntPillKind.variation,
       text = null,
       color = null,
       filled = false,
       icon = null,
       complement = null;

  const CntMetricPill.rentability(
    this.value, {
    super.key,
    this.decimals = 1,
    this.fullLabel = false,
    this.onBrandField = false,
    this.complement,
    this.fontSize = 11.5,
  }) : kind = CntPillKind.rentability,
       text = null,
       color = null,
       filled = false,
       icon = null;

  const CntMetricPill.reference(
    this.value, {
    super.key,
    this.decimals = 2,
    this.onBrandField = false,
    this.fontSize = 11.5,
  }) : kind = CntPillKind.reference,
       text = null,
       color = null,
       filled = false,
       icon = null,
       fullLabel = true,
       complement = null;

  bool get _metric =>
      kind == CntPillKind.variation ||
      kind == CntPillKind.rentability ||
      kind == CntPillKind.reference;

  @override
  Widget build(BuildContext context) {
    if (!_metric) {
      return _chip(context, text ?? '', color ?? context.cnt.textSecondary);
    }
    return LayoutBuilder(
      builder: (context, c) {
        final narrow = !fullLabel && c.maxWidth.isFinite && c.maxWidth < 400;
        final v = value;
        final shown = v == null ? '—' : pct(v, d: decimals, sign: true);
        final label = switch (kind) {
          CntPillKind.variation => narrow ? 'Var.' : 'Variação',
          CntPillKind.rentability => narrow ? 'Rentab.' : 'Rentabilidade',
          CntPillKind.reference => 'desde Mar/20',
          _ => '',
        };
        final extra = complement == null ? '' : ' · $complement';
        final pill = _metricBody(context, '$label $shown$extra', v);
        if (!c.maxWidth.isFinite) return pill;
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: pill,
        );
      },
    );
  }

  Widget _metricBody(BuildContext context, String label, double? v) {
    final theme = onBrandField ? CntTheme.dark : context.cnt;
    final signal = v == null
        ? theme.textSecondary
        : v >= 0
        ? theme.positive
        : theme.negative;
    final rent = kind == CntPillKind.rentability;
    final weight = rent ? FontWeight.w800 : FontWeight.w600;
    return Container(
      key: ValueKey(kind.name),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: rent
            ? signal.withValues(alpha: .06)
            : (kind == CntPillKind.reference
                  ? signal.withValues(alpha: .06)
                  : Colors.transparent),
        borderRadius: BorderRadius.circular(999),
        border: rent ? null : Border.all(color: signal.withValues(alpha: .7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (rent) ...[
            Container(
              key: const Key('cnt-rentability-bar'),
              width: 2,
              height: fontSize + 4,
              decoration: BoxDecoration(
                color: signal,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 6),
          ],
          if (kind == CntPillKind.variation && v != null) ...[
            Icon(
              v >= 0 ? Icons.north_east : Icons.south_east,
              size: fontSize + 2,
              color: signal,
            ),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: weight,
              color: signal,
              fontFeatures: tnum,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }

  Color _readable(CntTheme theme, Color tone, Color background) {
    for (final surface in [theme.surfaceCard, theme.surfaceElevated]) {
      final a = tone.computeLuminance() + .05;
      final b = Color.alphaBlend(background, surface).computeLuminance() + .05;
      if ((a > b ? a / b : b / a) < 4.5) return theme.textPrimary;
    }
    return tone;
  }

  Widget _chip(BuildContext context, String label, Color color) {
    final theme = context.cnt;
    // Preenchido mantém o hex pedido (esmeralda de marca) e escolhe a tinta que passa AA.
    // Contorno no claro desce o tom, senão `#10B981` como texto fica em 2,54:1.
    final tone = filled ? color : theme.tone(color);
    final bg = filled ? color : tone.withValues(alpha: .13);
    final fg = filled ? theme.onFill(color) : _readable(theme, tone, bg);
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: filled ? null : Border.all(color: tone.withValues(alpha: .28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 2, color: fg),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: fg,
              fontFeatures: tnum,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, c) {
        if (!c.maxWidth.isFinite) return chip;
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: chip,
        );
      },
    );
  }
}

/// Atalho das pílulas de status. O cromado mora em [CntMetricPill].
class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final bool filled;
  final IconData? icon;
  final double fontSize;
  const Pill(
    this.text, {
    super.key,
    required this.color,
    this.filled = false,
    this.icon,
    this.fontSize = 11.5,
  });

  @override
  Widget build(BuildContext context) => CntMetricPill.neutral(
    text,
    color: color,
    filled: filled,
    icon: icon,
    fontSize: fontSize,
  );
}
