import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class Issuer {
  final String ticker;
  final String root;
  final String cnpj;
  final String cvmCode;
  final String shortName;
  final String situation;

  const Issuer({
    required this.ticker,
    required this.root,
    required this.cnpj,
    required this.cvmCode,
    required this.shortName,
    this.situation = '',
  });

  factory Issuer.fromJson(Map<String, dynamic> json) => Issuer(
    ticker: (json['ticker'] ?? '').toString().trim().toUpperCase(),
    root: (json['root'] ?? '').toString().trim().toUpperCase(),
    cnpj: normalizeCnpj((json['cnpj'] ?? '').toString()),
    cvmCode: (json['cvmCode'] ?? '').toString().trim(),
    shortName: (json['shortName'] ?? '').toString().trim(),
    situation: (json['situation'] ?? '').toString().trim(),
  );

  Map<String, dynamic> toJson() => {
    'ticker': ticker,
    'root': root,
    'cnpj': cnpj,
    'cvmCode': cvmCode,
    'shortName': shortName,
    if (situation.isNotEmpty) 'situation': situation,
  };
}

String normalizeCnpj(String raw) {
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return '';
  return digits.padLeft(14, '0');
}

String normCode(String raw) {
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return '';
  return digits.replaceFirst(RegExp(r'^0+'), '');
}

List<Issuer> issuersFromJson(dynamic raw) {
  final list = raw is Map && raw['issuers'] is List
      ? raw['issuers'] as List
      : raw;
  if (list is! List) return const [];
  return [
    for (final item in list)
      if (item is Map) Issuer.fromJson(Map<String, dynamic>.from(item)),
  ];
}

class IssuerCatalog {
  static Future<List<Issuer>> load() async {
    final raw = await rootBundle.loadString('assets/issuer_map.json');
    return issuersFromJson(jsonDecode(raw));
  }
}
