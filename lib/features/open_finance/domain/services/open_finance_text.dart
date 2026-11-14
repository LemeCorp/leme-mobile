const _accents = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'é': 'e', 'ê': 'e', 'í': 'i', //
  'ó': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u', 'ü': 'u', 'ç': 'c',
};

/// Minúsculas, sem acento e com hífen/sublinhado virando espaço, para
/// comparar nomes de bancos, categorias e descrições.
String normalizeForMatching(String text) => text
    .toLowerCase()
    .split('')
    .map((char) => _accents[char] ?? char)
    .join()
    .replaceAll(RegExp(r'[-_]+'), ' ');

/// O texto contém [term] como palavra(s) inteira(s).
bool containsWord(String normalizedText, String term) => RegExp(
  '(^|[^a-z0-9])${RegExp.escape(term)}(\$|[^a-z0-9])',
).hasMatch(normalizedText);
