# VCX-001 · Inventário estático

Caminhos relativos à raiz. Números após @ indicam declarações.

- lib/design_system/brand_mark.dart — BrandMarkVariant@5, BrandMark@8
- lib/design_system/cnt_app_shell.dart — CntAppShell@23, _CntAppShellState@30, _Frame@229, _PortfolioPanel@309, _Sidebar@399
- lib/design_system/cnt_asset_logo.dart — CntAssetLogo@7
- lib/design_system/cnt_chart_container.dart — CntChartContainer@8
- lib/design_system/cnt_empty_state.dart — CntEmptyState@7
- lib/design_system/cnt_icons.dart — CntIcon@5, CntGlyph@7
- lib/design_system/cnt_kpi_card.dart — CntKpiCard@7
- lib/design_system/cnt_metric_pill.dart — CntPillKind@6, CntMetricPill@17, Pill@226
- lib/design_system/cnt_micro_charts.dart — ProgressBar@9, Sparkline@78
- lib/design_system/cnt_navigation.dart — CntShellScope@5, CntDestination@32
- lib/design_system/cnt_section_card.dart — SectionHeader@5, CntSectionCard@72
- lib/design_system/cnt_theme.dart — CntTheme@39, CntThemeX@283
- lib/design_system/cnt_theme_selector.dart — CntThemeSelector@7
- lib/design_system/design_system.dart — exportações e funções
- lib/design_system/layout.dart — CntViewport@22

## Tokens e contraste WCAG 2.2

Fonte em lib/design_system/cnt_theme.dart. Luminância sRGB linearizada, razão (L maior + 0,05) / (L menor + 0,05). Pares opacos calculados no código, sem inferir contraste de pixels, gradientes ou transparências. AA exige 4,5 para texto comum e 3 para texto grande ou informação gráfica essencial.

- 40 fontFamily = 'IBM Plex Sans';
- 41 controlRadius = 8.0;
- 42 cardRadius = 12.0;
- 43 dialogRadius = 16.0;
- 44 cardPadding = 16.0;
- 45 pagePadding = 24.0;
- 46 iconGap = 8.0;
- 47 sectionGap = 12.0;
- 48 gridGap = 16.0;
- 49 touchTarget = 48.0;

### Escuro

Token | Linha | RGB | sobre card | sobre canvas
---|---|---|---|---
primary|207|#9D7BFF|5.22|5.89
onPrimary|208|#151126|1.13|1.00
accent|209|#C4B5FD|8.85|9.98
info|210|#38BDF8|7.63|8.60
surfaceCanvas|211|#151126|1.13|1.00
surfaceCard|212|#231B38|1.00|1.13
surfaceElevated|213|#281F3E|1.05|1.19
sidebarBg|214|#151126|1.13|1.00
brandEmerald|215|#10B981|6.44|7.26
brandEmeraldBright|216|#00E599|9.86|11.11
brandCobalt|217|#2563EB|3.16|3.56
positive|218|#34D399|8.50|9.58
negative|219|#FB7185|6.07|6.84
warning|220|#FBBF24|9.79|11.03
textPrimary|221|#F5F3FF|14.90|16.79
textSecondary|222|#BEB5D2|8.35|9.41
borderSubtle|223|#43365B|1.49|1.68
textOnEmerald|224|#06281C|1.03|1.16
sidebarText|225|#FFFFFF|16.34|18.42
textCobalt|227|#60A5FA|6.43|7.25
dangerFill|228|#BE123C|2.60|2.93
ibov|229|#38BDF8|7.63|8.60
ifix|230|#8B5CF6|3.86|4.35
ivvb|231|#F97316|5.83|6.57
dividendHighStart|232|#059669|4.34|4.89
dividendHighEnd|233|#10B981|6.44|7.26
dividendLowStart|234|#1D4ED8|2.44|2.75
dividendLowEnd|235|#2563EB|3.16|3.56

Relação onPrimary / primary 5.89

### Claro

Token | Linha | RGB | sobre card | sobre canvas
---|---|---|---|---
primary|241|#6335C9|7.28|6.64
onPrimary|242|#FFFFFF|1.00|1.10
accent|243|#5933A6|8.58|7.82
info|244|#0369A1|5.93|5.41
surfaceCanvas|245|#F5F3FF|1.10|1.00
surfaceCard|246|#FFFFFF|1.00|1.10
surfaceElevated|247|#F9F8FF|1.06|1.04
sidebarBg|248|#151126|18.42|16.79
brandEmerald|249|#10B981|2.54|2.31
brandEmeraldBright|250|#00E599|1.66|1.51
brandCobalt|251|#2563EB|5.17|4.71
positive|252|#047857|5.48|5.00
negative|253|#BE123C|6.29|5.73
warning|254|#92400E|7.09|6.46
textPrimary|255|#151126|18.42|16.79
textSecondary|256|#334155|10.35|9.44
borderSubtle|257|#DFD8F3|1.38|1.26
textOnEmerald|258|#06281C|15.81|14.42
sidebarText|259|#FFFFFF|1.00|1.10
textCobalt|261|#1D4ED8|6.70|6.11
dangerFill|262|#BE123C|6.29|5.73
ibov|263|#0369A1|5.93|5.41
ifix|264|#6D28D9|7.10|6.48
ivvb|265|#C2410C|5.18|4.72
dividendHighStart|266|#047857|5.48|5.00
dividendHighEnd|267|#059669|3.77|3.44
dividendLowStart|268|#1D4ED8|6.70|6.11
dividendLowEnd|269|#2563EB|5.17|4.71

Relação onPrimary / primary 7.28

### Matriz de renda

lib/pages/income/heatmap.dart @7–8, 91–98. Texto preto acima de 0,179 de luminância e branco nos outros casos.

- _dark #30263f 14.24, #413063 11.49, #6243a0 7.42, #8155d0 5.07, #b294ff 8.57
- _light #eee7fc 17.47, #ded0ff 14.57, #bca3f6 9.71, #9166df 5.17, #6335c9 7.28

## Adoção nas páginas e galeria

Contagem lexical de ocorrências, incluindo ramos condicionais. Zero não exclui uso indireto. Gráfico conta construtores de CntChartContainer, sem métodos estáticos.

Arquivo | Seção | KPI | Gráfico | Lucide | Material | Tamanho local | Insets | Choice | Filter | Logo ativo
---|---|---|---|---|---|---|---|---|---|---
lib/pages/carteira.dart | 2|0|0|0|8|0|3|1|1|1
lib/pages/config.dart | 4|0|0|0|13|7|3|0|0|0
lib/pages/config_live.dart | 2|0|0|0|2|5|2|0|0|0
lib/pages/dashboard/editor.dart | 0|0|0|0|6|0|3|0|0|0
lib/pages/dashboard/history.dart | 1|0|0|0|0|0|0|1|0|0
lib/pages/dashboard/layout.dart | 0|0|0|0|0|0|0|0|0|0
lib/pages/eventos.dart | 3|0|0|0|7|13|9|1|0|0
lib/pages/income/heatmap.dart | 1|0|0|0|0|0|2|2|0|1
lib/pages/intelligence/panels.dart | 0|0|0|0|0|0|2|0|0|1
lib/pages/intelligence.dart | 0|0|0|0|2|0|3|2|0|1
lib/pages/lancamentos.dart | 0|0|0|0|9|4|8|1|0|0
lib/pages/portfolio/metrics.dart | 0|0|0|0|0|0|0|0|0|0
lib/pages/proventos.dart | 3|0|0|0|1|2|2|1|0|1
lib/pages/rentab.dart | 2|0|0|0|2|7|6|0|0|0
lib/pages/resumo.dart | 2|0|0|0|4|1|3|0|0|0
lib/main_gallery.dart | 2|0|0|2|0|0|2|0|0|1
lib/design_system/cnt_app_shell.dart | 0|0|0|0|4|10|5|0|0|0
