import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'format.dart';
import 'logos.dart';
import 'models.dart';
import 'state.dart';
import 'theme.dart';

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accent;
  final VoidCallback? onTap;
  final bool glow;
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.accent, this.onTap, this.glow = false});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final a = accent;
    final r = BorderRadius.circular(22);
    return Container(
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: LinearGradient(
          colors: p.dark ? [const Color(0xFF111B30), p.card] : [Colors.white, const Color(0xFFFAFBFE)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        border: Border.all(color: a == null ? p.border : a.withValues(alpha: p.dark ? .30 : .24)),
        boxShadow: p.dark
            ? [BoxShadow(color: Colors.black.withValues(alpha: .35), blurRadius: 24, offset: const Offset(0, 10))]
            : const [BoxShadow(color: Color(0x140F172A), blurRadius: 24, offset: Offset(0, 8))],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: Stack(children: [
          if (a != null && glow)
            Positioned(
              right: -60,
              top: -60,
              child: IgnorePointer(
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [a.withValues(alpha: p.dark ? .22 : .14), a.withValues(alpha: 0)]),
                  ),
                ),
              ),
            ),
          // brilho sutil na borda superior
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: IgnorePointer(
              child: Container(
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    Colors.white.withValues(alpha: 0),
                    Colors.white.withValues(alpha: p.dark ? .16 : .9),
                    Colors.white.withValues(alpha: 0),
                  ]),
                ),
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: r,
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
          ),
        ]),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? color;
  final Widget? trailing;
  const SectionHeader(this.title, {super.key, this.subtitle, this.icon, this.color, this.trailing});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Row(children: [
      if (icon != null) ...[
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
              color: (color ?? kEmerald).withValues(alpha: .14), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 19, color: color ?? kEmerald),
        ),
        const SizedBox(width: 10),
      ],
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.text)),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(subtitle!, style: TextStyle(fontSize: 12, color: p.muted)),
            ),
        ]),
      ),
      ?trailing,
    ]);
  }
}

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final bool filled;
  final IconData? icon;
  final double fontSize;
  const Pill(this.text, {super.key, required this.color, this.filled = false, this.icon, this.fontSize = 11.5});
  @override
  Widget build(BuildContext context) {
    final fg = filled ? Colors.white : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: filled ? color : color.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(99),
        border: filled ? null : Border.all(color: color.withValues(alpha: .28)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: fontSize + 2, color: fg), const SizedBox(width: 3)],
        Text(text,
            style: TextStyle(
                fontSize: fontSize, fontWeight: FontWeight.w700, color: fg, fontFeatures: tnum, height: 1.1)),
      ]),
    );
  }
}

/// Pill colorido para variação / rentabilidade.
class DeltaPill extends StatelessWidget {
  final String label;
  final double? value;
  final int d;
  const DeltaPill(this.label, this.value, {super.key, this.d = 1});
  @override
  Widget build(BuildContext context) {
    final v = value;
    if (v == null) return Pill('$label —', color: context.pal.faint);
    final c = v >= 0 ? kEmerald : kRose;
    return Pill('$label ${pct(v, d: d, sign: true)}', color: c, icon: v >= 0 ? Icons.north_east_rounded : Icons.south_east_rounded);
  }
}

class TickerBadge extends StatelessWidget {
  final String ticker;
  final Color color;
  final double size;
  final String? assetClass;
  const TickerBadge(this.ticker, {super.key, required this.color, this.size = 42, this.assetClass});
  @override
  Widget build(BuildContext context) {
    final st = AppScope.of(context);
    return AssetLogo(ticker, assetClass: assetClass ?? st.classOfTicker(ticker), size: size, color: color);
  }
}

class ProgressBar extends StatelessWidget {
  final double value;
  final Color color;
  final double height;
  final double? marker;
  const ProgressBar({super.key, required this.value, required this.color, this.height = 8, this.marker});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 1).toDouble()),
      duration: const Duration(milliseconds: 950),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        return SizedBox(
          height: height + (marker != null ? 6 : 0),
          child: Stack(alignment: Alignment.centerLeft, clipBehavior: Clip.none, children: [
            Container(
                height: height,
                decoration: BoxDecoration(
                    color: p.dark ? const Color(0xFF1E293B) : const Color(0xFFE8EDF5),
                    borderRadius: BorderRadius.circular(99))),
            Container(
              width: w * v,
              height: height,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [color.withValues(alpha: .75), color]),
                borderRadius: BorderRadius.circular(99),
                boxShadow: [BoxShadow(color: color.withValues(alpha: .35), blurRadius: 8)],
              ),
            ),
            if (marker != null)
              Positioned(
                left: (w * marker!.clamp(0, 1)) - 1.5,
                child: Container(
                    width: 3,
                    height: height + 6,
                    decoration: BoxDecoration(color: p.text, borderRadius: BorderRadius.circular(2))),
              ),
          ]),
        );
      }),
    );
  }
}

/// Mini gráfico de linha (fl_chart) com gradiente e tooltip ao toque.
class Sparkline extends StatelessWidget {
  final List<double> values;
  final Color color;
  final double height;
  final String Function(int i, double v)? label;
  const Sparkline(this.values, {super.key, required this.color, this.height = 38, this.label});
  @override
  Widget build(BuildContext context) {
    if (values.length < 2) return SizedBox(height: height);
    final mn = values.reduce(math.min), mx = values.reduce(math.max);
    final pad = (mx - mn).abs() < 1e-9 ? 1.0 : (mx - mn) * .12;
    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minY: mn - pad,
          maxY: mx + pad,
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
            enabled: label != null,
            handleBuiltInTouches: true,
            getTouchedSpotIndicator: (bar, idx) => idx
                .map((_) => TouchedSpotIndicatorData(
                    FlLine(color: color.withValues(alpha: .5), strokeWidth: 1, dashArray: [3, 3]),
                    FlDotData(
                        getDotPainter: (s, a, b, c) =>
                            FlDotCirclePainter(radius: 3.5, color: color, strokeWidth: 2, strokeColor: Colors.white))))
                .toList(),
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => const Color(0xF20B1220),
              tooltipBorderRadius: BorderRadius.circular(8),
              tooltipPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              getTooltipItems: (spots) => spots
                  .map((s) => LineTooltipItem(label!(s.x.toInt(), s.y),
                      const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w600, fontFeatures: tnum)))
                  .toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [for (var i = 0; i < values.length; i++) FlSpot(i.toDouble(), values[i])],
              isCurved: true,
              curveSmoothness: .3,
              preventCurveOverShooting: true,
              color: color,
              barWidth: 2.2,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                    colors: [color.withValues(alpha: .35), color.withValues(alpha: 0)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter),
              ),
            ),
          ],
        ),
        duration: const Duration(milliseconds: 400),
      ),
    );
  }
}

class KpiCard extends StatelessWidget {
  final String title, value;
  final String? sub;
  final IconData icon;
  final Color color;
  final List<double> spark;
  final String Function(int, double)? sparkLabel;
  final double? progress;
  final int subLines;
  const KpiCard({
    this.subLines = 1,
    super.key,
    required this.title,
    required this.value,
    this.sub,
    required this.icon,
    required this.color,
    this.spark = const [],
    this.sparkLabel,
    this.progress,
  });
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return AppCard(
      accent: color,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: SizedBox(
        height: 136,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: color.withValues(alpha: .16), borderRadius: BorderRadius.circular(9)),
              child: Icon(icon, size: 15, color: color),
            ),
            const SizedBox(width: 8),
            Expanded(
                child: Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: p.muted, fontWeight: FontWeight.w600))),
          ]),
          const SizedBox(height: 10),
          FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: numStyle(context, size: 19, w: FontWeight.w800))),
          if (sub != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(sub!,
                  maxLines: subLines,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: p.muted, fontFeatures: tnum)),
            ),
          const Spacer(),
          if (progress != null) ...[
            ProgressBar(value: progress!, color: color, height: 6),
            const SizedBox(height: 6),
          ],
          if (spark.length > 1) Sparkline(spark, color: color, height: progress != null ? 22 : 34, label: sparkLabel),
        ]),
      ),
    );
  }
}

class TxnTile extends StatelessWidget {
  final Txn t;
  final bool showTicker;
  const TxnTile(this.t, {super.key, this.showTicker = true});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final m = metaOf(t.assetClass);
    final c = t.isBuy ? kEmerald : kRose;
    final balance = isBalanceClass(t.assetClass);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(children: [
        if (showTicker) TickerBadge(t.ticker, color: m.color, size: 38) else
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: c.withValues(alpha: .14), borderRadius: BorderRadius.circular(10)),
            child: Icon(t.isBuy ? Icons.add_rounded : Icons.remove_rounded, color: c, size: 20),
          ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              if (showTicker)
                Flexible(
                    child: Text(t.ticker,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.w700, color: p.text, fontSize: 14))),
              if (showTicker) const SizedBox(width: 6),
              Pill(t.isBuy ? 'Compra' : 'Venda', color: c, fontSize: 10.5),
            ]),
            const SizedBox(height: 3),
            Text(
              balance
                  ? '${dateBr(t.date)} · ${m.label}'
                  : '${dateBr(t.date)} · ${qty(t.quantity)} × ${money(t.unitPrice, t.currency)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, color: p.muted, fontFeatures: tnum),
            ),
          ]),
        ),
        const SizedBox(width: 8),
        Text('${t.isBuy ? '' : '−'}${money(t.total, t.currency)}',
            style: numStyle(context, size: 13.5, w: FontWeight.w700, color: t.isBuy ? p.text : kRose)),
      ]),
    );
  }
}

/// Folha de detalhes de um ativo + histórico de lançamentos.
void showAssetSheet(BuildContext context, Position pos) {
  final st = AppScope.of(context);
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.pal.card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .86,
      maxChildSize: .96,
      minChildSize: .4,
      builder: (ctx, sc) {
        final p = ctx.pal;
        final m = metaOf(pos.assetClass);
        final txns = st.txnsOf(pos.ticker);
        final divs = st.divsOf(pos.ticker);
        final divSum = divs.fold(0.0, (a, d) => a + d.netAmount);
        final cur = pos.currency;
        final tiles = <(String, String, Color?)>[
          if (!pos.balanceClass && pos.quantity != null) ('Quantidade', qty(pos.quantity!), null),
          if (pos.averagePrice != null) ('Preço médio', money(pos.averagePrice!, cur), null),
          if (pos.currentPrice != null) ('Preço atual', money(pos.currentPrice!, cur), null),
          if (pos.dayChangePct != null)
            ('Variação do dia', pct(pos.dayChangePct!, d: 2, sign: true), pos.dayChangePct! >= 0 ? kEmerald : kRose),
          ('Variação (preço)', pos.variation == null ? '—' : pct(pos.variation!, sign: true),
              (pos.variation ?? 0) >= 0 ? kEmerald : kRose),
          ('Rentabilidade (c/ proventos)', pos.totalReturn == null ? '—' : pct(pos.totalReturn!, sign: true),
              (pos.totalReturn ?? 0) >= 0 ? kEmerald : kRose),
          ('Custo', brl(pos.costBrl(st.fx)), null),
          ('% Carteira', pct(st.assetPct(pos), d: 2), null),
          ('% Ideal', pct(pos.idealPercent, d: 2), null),
          ('Nota', pos.note == null ? '—' : dec(pos.note!, 0), kGold),
          if (pos.indexer != null) ('Indexador', pos.indexer!, null),
          if (pos.institution != null) ('Instituição', pos.institution!, null),
          if (cur == 'USD') ('Saldo em US\$', usd(pos.nativeValue()), null),
        ];
        return ListView(controller: sc, padding: const EdgeInsets.fromLTRB(18, 10, 18, 28), children: [
          Center(
              child: Container(
                  width: 42, height: 4.5, decoration: BoxDecoration(color: p.border, borderRadius: BorderRadius.circular(9)))),
          const SizedBox(height: 16),
          Row(children: [
            TickerBadge(pos.ticker, color: m.color, size: 52),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(pos.ticker, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
                if (pos.name != pos.ticker)
                  Text(pos.name, maxLines: 2, style: TextStyle(fontSize: 12, color: p.muted)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  Pill(m.label, color: m.color, icon: m.icon),
                  st.shouldBuy(pos)
                      ? const Pill('Comprar', color: kEmerald, filled: true)
                      : Pill('Aguardar', color: p.faint),
                ]),
              ]),
            ),
          ]),
          const SizedBox(height: 18),
          Text('Saldo atual', style: TextStyle(fontSize: 12, color: p.muted)),
          Text(brl(st.value(pos)), style: numStyle(ctx, size: 28, w: FontWeight.w800)),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (c, cons) {
            final w = (cons.maxWidth - 10) / 2;
            return Wrap(spacing: 10, runSpacing: 10, children: [
              for (final t in tiles)
                Container(
                  width: w,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: p.cardHi, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.border)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.$1, style: TextStyle(fontSize: 11, color: p.muted)),
                    const SizedBox(height: 4),
                    Text(t.$2,
                        maxLines: 2,
                        style: numStyle(ctx, size: 14.5, w: FontWeight.w700, color: t.$3)),
                  ]),
                ),
            ]);
          }),
          if (divs.isNotEmpty) ...[
            const SizedBox(height: 22),
            SectionHeader('Proventos 2026', subtitle: '${divs.length} pagamentos · ${brl(divSum)}', icon: Icons.payments_rounded),
            const SizedBox(height: 8),
            for (final d in divs.take(12))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  Expanded(
                      child: Text('${d.typeLabel} · pagto ${dateBr(d.payDate)}',
                          style: TextStyle(fontSize: 12.5, color: p.muted))),
                  Text(brl(d.netAmount), style: numStyle(ctx, size: 13)),
                  const SizedBox(width: 8),
                  Pill(d.paid ? 'Pago' : 'A receber', color: d.paid ? kEmerald : kGold, fontSize: 10),
                ]),
              ),
          ],
          const SizedBox(height: 22),
          SectionHeader('Histórico de lançamentos', subtitle: '${txns.length} lançamentos', icon: Icons.receipt_long_rounded, color: kCobalt),
          const SizedBox(height: 6),
          if (txns.isEmpty)
            Padding(padding: const EdgeInsets.all(12), child: Text('Nenhum lançamento.', style: TextStyle(color: p.muted))),
          for (final t in txns.take(300)) ...[TxnTile(t, showTicker: false), Divider(height: 1, color: p.border)],
        ]);
      },
    ),
  );
}
