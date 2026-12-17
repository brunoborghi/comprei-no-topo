import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum Tile {
  nav('Patrimônio'),
  returns('Rentabilidade'),
  income('Proventos'),
  history('Evolução patrimonial'),
  allocation('Alocação por classe'),
  benchmarks('Comparativo de benchmarks'),
  targets('Metas de alocação'),
  positions('Principais posições'),
  events('Próximos eventos'),
  concentration('Concentração'),
  news('Notícias');

  final String label;
  const Tile(this.label);
}

typedef Layout = Map<Tile, bool>; // insertion order, true spans the row
const presets = <String, Layout>{
  'Executivo': {
    Tile.nav: false,
    Tile.returns: false,
    Tile.income: false,
    Tile.history: true,
    Tile.events: false,
    Tile.benchmarks: false,
    Tile.allocation: false,
    Tile.targets: false,
  },
  'Renda Passiva': {
    Tile.income: true,
    Tile.events: false,
    Tile.news: false,
    Tile.nav: false,
    Tile.targets: false,
    Tile.history: true,
  },
  'Analítico': {
    Tile.nav: false,
    Tile.returns: false,
    Tile.income: false,
    Tile.history: true,
    Tile.benchmarks: true,
    Tile.allocation: false,
    Tile.concentration: false,
    Tile.positions: false,
    Tile.targets: false,
    Tile.events: false,
    Tile.news: false,
  },
};

class Layouts {
  static const key = 'cnt_dashboard_layouts';
  final String active;
  final Map<String, Layout> custom;
  const Layouts([this.active = 'Executivo', this.custom = const {}]);
  Layout get current => presets[active] ?? custom[active]!;
  Iterable<String> get names => [...presets.keys, ...custom.keys];
  Layouts save(String name, Layout draft, {String? replacing}) {
    if (name.trim().isEmpty ||
        draft.isEmpty ||
        presets.containsKey(replacing) ||
        names.any(
          (n) =>
              n != replacing &&
              n.trim().toLowerCase() == name.trim().toLowerCase(),
        )) {
      throw ArgumentError('Nome ou layout inválido');
    }
    final next = {...custom}..remove(replacing);
    next[name] = Map.unmodifiable(draft);
    return Layouts(name, Map.unmodifiable(next));
  }

  Layouts delete() =>
      Layouts('Executivo', Map.unmodifiable({...custom}..remove(active)));
  String encode() => jsonEncode({
    'version': 2,
    'active': active,
    'custom': custom.map(
      (name, layout) => MapEntry(name, [
        for (final item in layout.entries)
          {'id': item.key.name, 'wide': item.value},
      ]),
    ),
  });
  static Layouts decode(String? source) {
    if (source == null) return const Layouts();
    final data = jsonDecode(source) as Map<String, dynamic>;
    final version = data['version'];
    if (version != 1 && version != 2) {
      throw const FormatException('Versão desconhecida');
    }
    var result = const Layouts();
    for (final entry in (data['custom'] as Map<String, dynamic>).entries) {
      final layout = <Tile, bool>{};
      for (final row in entry.value as List) {
        // Version 1 stores ordered IDs without size.
        final id = version == 1 ? row : row['id'];
        final tile = Tile.values.byName(id as String);
        if (layout.containsKey(tile) ||
            (version == 2 && row['wide'] is! bool)) {
          throw const FormatException('Widget repetido ou largura inválida');
        }
        layout[tile] = version == 2 && row['wide'] == true;
      }
      result = result.save(entry.key, layout);
    }
    final name = data['active'] as String;
    return Layouts(
      result.names.contains(name) ? name : 'Executivo',
      result.custom,
    );
  }

  static Future<Layouts> read() async {
    final prefs = await SharedPreferences.getInstance();
    return decode(prefs.getString(key));
  }

  Future<void> persist() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      if (!await prefs.setString(key, encode())) {
        throw StateError('Layout não gravado');
      }
    } catch (_) {
      // setString updates the in-memory cache before writing to disk.
      await prefs.reload();
      rethrow;
    }
  }
}
