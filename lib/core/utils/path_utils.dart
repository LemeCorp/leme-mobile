import 'dart:ui';

/// Converte dados de path SVG em [Path] (preenchimento par-ímpar).
///
/// Aceita só comandos absolutos `M`, `L`, `C` e `Z` com números separados por
/// espaço, o formato dos desenhos vetorizados da marca.
Path parseSvgPath(String data) {
  final path = Path()..fillType = PathFillType.evenOdd;
  for (final command in RegExp('([MLCZ])([^MLCZ]*)').allMatches(data)) {
    final v = command[2]!
        .split(' ')
        .where((s) => s.isNotEmpty)
        .map(double.parse)
        .toList();
    switch (command[1]) {
      case 'M':
        path.moveTo(v[0], v[1]);
      case 'L':
        path.lineTo(v[0], v[1]);
      case 'C':
        path.cubicTo(v[0], v[1], v[2], v[3], v[4], v[5]);
      case 'Z':
        path.close();
    }
  }
  return path;
}

/// [path] com os furos preenchidos, como o miolo das letras.
Path fillHoles(Path path) => path.computeMetrics().fold(
  Path(),
  (union, contour) => Path.combine(
    PathOperation.union,
    union,
    contour.extractPath(0, contour.length),
  ),
);
