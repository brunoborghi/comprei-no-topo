const _foldedFrom = 'áàâãäåéèêëíìîïóòôõöúùûüçñýÁÀÂÃÄÅÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑÝ';
const _foldedTo = 'aaaaaaeeeeiiiiooooouuuucnyAAAAAAEEEEIIIIOOOOOUUUUCNY';

/// Minúsculas sem acento, para comparar título, categoria e nome de emissor.
String foldAscii(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    final index = _foldedFrom.indexOf(char);
    buffer.write(index >= 0 ? _foldedTo[index] : char);
  }
  return buffer.toString().toLowerCase();
}
