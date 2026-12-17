import 'observation.dart';

/// Caller supplies an audited public mapping. Never infer a sector from ticker.
final class SectorCatalog {
  final Uri source;
  final String license;
  final Coverage coverage;
  final Map<String, String> _sectors;

  SectorCatalog({
    required this.source,
    required this.license,
    required this.coverage,
    required Map<String, String> sectors,
  }) : _sectors = Map.unmodifiable(sectors) {
    if (!source.isScheme('https') ||
        source.host.isEmpty ||
        license.trim().isEmpty ||
        license.trim() == 'N/D') {
      throw ArgumentError('Fonte e licença obrigatórias');
    }
  }

  String sectorOf(String assetId) {
    final sector = _sectors[assetId]?.trim();
    return sector == null || sector.isEmpty ? 'N/D' : sector;
  }

  String? localReason(String assetId, String eventSector) {
    final sector = sectorOf(assetId);
    return sector != 'N/D' && sector == eventSector.trim()
        ? 'Mesmo setor do evento: $sector'
        : null;
  }
}
