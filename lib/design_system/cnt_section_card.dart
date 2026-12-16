import 'package:material_ui/material_ui.dart';

import '../theme.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? color;
  final Widget? trailing;
  const SectionHeader(
    this.title, {
    super.key,
    this.subtitle,
    this.icon,
    this.color,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.cnt;
    final tone = t.tone(color ?? t.primary);
    final stack =
        trailing != null && MediaQuery.textScalerOf(context).scale(16) > 20;
    final heading = Row(
      children: [
        if (icon != null) ...[
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: tone.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: tone),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: t.textPrimary,
                ),
              ),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: t.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (!stack && trailing != null) trailing!,
      ],
    );
    return stack
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [heading, trailing!],
          )
        : heading;
  }
}

/// Card com gradiente, borda, sombra e fio de 1 px no topo.
class CntSectionCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accent;
  final VoidCallback? onTap;
  final bool glow;
  final String? title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;

  const CntSectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(CntTheme.cardPadding),
    this.accent,
    this.onTap,
    this.glow = false,
    this.title,
    this.subtitle,
    this.icon,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.cnt;
    final a = accent == null ? null : t.tone(accent!);
    final r = BorderRadius.circular(CntTheme.cardRadius);
    final body = title == null
        ? child
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title!,
                subtitle: subtitle,
                icon: icon,
                color: a,
                trailing: trailing,
              ),
              const SizedBox(height: 16),
              child,
            ],
          );
    return Container(
      constraints: onTap == null
          ? null
          : const BoxConstraints(
              minHeight: CntTheme.touchTarget,
              minWidth: CntTheme.touchTarget,
            ),
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: LinearGradient(
          colors: t.isDark
              ? [t.surfaceElevated, t.surfaceCard]
              : [t.surfaceCard, t.surfaceElevated],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        border: Border.all(
          color: a == null
              ? t.borderSubtle
              : a.withValues(alpha: t.isDark ? .30 : .24),
        ),
        boxShadow: [
          BoxShadow(
            color: t.isDark ? const Color(0x59000000) : const Color(0x140F172A),
            blurRadius: 24,
            offset: Offset(0, t.isDark ? 10 : 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: Stack(
          children: [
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
                      gradient: RadialGradient(
                        colors: [
                          a.withValues(alpha: t.isDark ? .22 : .14),
                          a.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: IgnorePointer(
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0x00FFFFFF),
                        Color(0xFFFFFFFF)
                            .withValues(alpha: t.isDark ? .16 : .90),
                        const Color(0x00FFFFFF),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: r,
                onTap: onTap,
                child: Padding(padding: padding, child: body),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
