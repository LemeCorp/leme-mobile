import 'package:finance_app_mobile/core/utils/path_utils.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Quadrado 10×10 com um furo 4×4 no meio.
  const squareWithHole = 'M0 0L10 0L10 10L0 10ZM3 3L3 7L7 7L7 3Z';

  group('parseSvgPath', () {
    test('lê comandos M, L e Z', () {
      final path = parseSvgPath(squareWithHole);

      expect(path.getBounds(), const Rect.fromLTRB(0, 0, 10, 10));
      expect(path.contains(const Offset(1, 1)), isTrue);
      expect(path.contains(const Offset(5, 5)), isFalse);
    });

    test('lê curvas C', () {
      final path = parseSvgPath('M0 0C0 10 10 10 10 0Z');

      expect(path.contains(const Offset(5, 5)), isTrue);
      expect(path.contains(const Offset(5, 9)), isFalse);
    });

    test('falha com dados inválidos', () {
      expect(() => parseSvgPath('M0 x'), throwsFormatException);
    });
  });

  group('fillHoles', () {
    test('preenche o furo e mantém o contorno', () {
      final filled = fillHoles(parseSvgPath(squareWithHole));

      expect(filled.contains(const Offset(5, 5)), isTrue);
      expect(filled.contains(const Offset(1, 1)), isTrue);
      expect(filled.contains(const Offset(11, 5)), isFalse);
    });
  });
}
