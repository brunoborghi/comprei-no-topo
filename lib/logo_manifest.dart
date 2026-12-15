/// Inventário físico de assets/logos. A origem se refere à cópia local,
/// não ao provedor original (sem recibos individuais no repositório).
enum LogoStatus { legacy, ambiguous }

class LogoEntry {
  final String market;
  final String instrument;
  final String assetClass;
  final String file;
  final String? issuer;
  final LogoStatus status;
  final String origin;
  final String condition;
  final String checked;

  const LogoEntry(
    this.market,
    this.instrument,
    this.assetClass,
    this.file, {
    this.issuer,
    this.status = LogoStatus.legacy,
    this.origin = 'Bundle bbc03b6, fornecedor não documentado',
    this.condition = 'Identificação visual legada, licença não comprovada',
    this.checked = '2026-12-15',
  });

  String get key => file.split('.').first;
}

const logoManifest = [
  LogoEntry('US', 'AMR', 'stocks_eua', 'AMR.png'),
  LogoEntry('UNKNOWN', 'ANT', '', 'ANT.png', status: LogoStatus.ambiguous),
  LogoEntry('B3', 'AURE3', 'acoes_br', 'AURE3.svg'),
  LogoEntry('B3', 'B3SA3', 'acoes_br', 'B3SA3.svg'),
  LogoEntry('B3', 'BBAS3', 'acoes_br', 'BBAS3.svg'),
  LogoEntry(
    'B3',
    'BBSE3',
    'acoes_br',
    'BBSE3.svg',
    status: LogoStatus.ambiguous,
  ),
  LogoEntry('US', 'BRK-B', 'stocks_eua', 'BRK-B.png'),
  LogoEntry('CRYPTO', 'BTC', 'cripto', 'BTC.svg'),
  LogoEntry('B3', 'BTLG11', 'fiis', 'BTLG11.svg', status: LogoStatus.ambiguous),
  LogoEntry('US', 'CROX', 'stocks_eua', 'CROX.png'),
  LogoEntry('B3', 'GARE11', 'fiis', 'GARE11.svg', status: LogoStatus.ambiguous),
  LogoEntry('US', 'GOOG', 'stocks_eua', 'GOOG.png'),
  LogoEntry('B3', 'HGRU11', 'fiis', 'HGRU11.svg', status: LogoStatus.ambiguous),
  LogoEntry('UNKNOWN', 'IRS', '', 'IRS.png', status: LogoStatus.ambiguous),
  LogoEntry('B3', 'ITSA4', 'acoes_br', 'ITSA4.svg'),
  LogoEntry('B3', 'KLBN11', 'acoes_br', 'KLBN11.svg'),
  LogoEntry('B3', 'KLBN4', 'acoes_br', 'KLBN4.svg'),
  LogoEntry('B3', 'MCCI11', 'fiis', 'MCCI11.svg', status: LogoStatus.ambiguous),
  LogoEntry('US', 'META', 'stocks_eua', 'META.png'),
  LogoEntry('BR', 'RDB-NU', 'renda_fixa', 'NUBANK.svg', issuer: 'NUBANK'),
  LogoEntry('US', 'NVDA', 'stocks_eua', 'NVDA.png'),
  LogoEntry('US', 'PAM', 'stocks_eua', 'PAM.png'),
  LogoEntry('B3', 'PETR4', 'acoes_br', 'PETR4.svg'),
  LogoEntry('B3', 'PMLL11', 'fiis', 'PMLL11.svg', status: LogoStatus.ambiguous),
  LogoEntry(
    'BR',
    'PREVIDENCIA',
    'previdencia',
    'PREVIDENCIA.svg',
    status: LogoStatus.ambiguous,
  ),
  LogoEntry('B3', 'RECR11', 'fiis', 'RECR11.svg', status: LogoStatus.ambiguous),
  LogoEntry('B3', 'ROXO34', 'bdrs', 'ROXO34.svg'),
  LogoEntry('US', 'SIRI', 'stocks_eua', 'SIRI.png'),
  LogoEntry(
    'BR',
    'TESOURO',
    'tesouro',
    'TESOURO.svg',
    status: LogoStatus.ambiguous,
  ),
  LogoEntry('B3', 'TRXF11', 'fiis', 'TRXF11.svg', status: LogoStatus.ambiguous),
  LogoEntry('B3', 'UNIP6', 'acoes_br', 'UNIP6.svg'),
  LogoEntry('B3', 'VALE3', 'acoes_br', 'VALE3.svg'),
  LogoEntry('B3', 'VAMO3', 'acoes_br', 'VAMO3.svg'),
  LogoEntry('B3', 'VGIP11', 'fiis', 'VGIP11.svg', status: LogoStatus.ambiguous),
  LogoEntry('B3', 'VISC11', 'fiis', 'VISC11.svg', status: LogoStatus.ambiguous),
  LogoEntry('US', 'VNOM', 'stocks_eua', 'VNOM.png'),
  LogoEntry('B3', 'XPLG11', 'fiis', 'XPLG11.svg', status: LogoStatus.ambiguous),
];
