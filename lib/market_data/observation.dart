enum Publication { dailySurvey, weeklyBulletin, macroRelease }

enum Measure { marketExpectation, actual, centralBankProjection }

enum Coverage { partial, complete }

/// Dates of reference and publication have different meanings. Null means
/// the source did not provide a publication timestamp.
final class PublicObservation {
  final Uri source;
  final String series, unit, horizon;
  final Publication publication;
  final Measure measure;
  final DateTime reference, collectedAt, validUntil;
  final DateTime? publishedAt;
  final Coverage coverage;
  final int? respondents;
  final num value;

  PublicObservation({
    required this.source,
    required this.series,
    required this.unit,
    required this.horizon,
    required this.publication,
    required this.measure,
    required this.reference,
    required this.collectedAt,
    required this.validUntil,
    required this.coverage,
    required this.value,
    this.publishedAt,
    this.respondents,
  }) {
    if (!source.isScheme('https') ||
        source.host.isEmpty ||
        [series, unit, horizon].any((s) => s.trim().isEmpty) ||
        !value.isFinite ||
        (respondents != null && respondents! <= 0) ||
        (publishedAt?.isAfter(collectedAt) ?? false) ||
        (publication != Publication.macroRelease &&
            measure != Measure.marketExpectation)) {
      throw ArgumentError('Observação pública inválida');
    }
  }
}
