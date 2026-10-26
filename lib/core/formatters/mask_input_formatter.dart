import 'package:flutter/services.dart';

/// Máscara de dígitos: cada `#` recebe um dígito e os demais caracteres são
/// inseridos automaticamente (ex.: `###.###.###-##`).
class MaskInputFormatter extends TextInputFormatter {
  final String mask;

  const MaskInputFormatter(this.mask);

  static const cpf = MaskInputFormatter('###.###.###-##');
  static const cep = MaskInputFormatter('#####-###');
  static const phone = MaskInputFormatter('(##) #####-####');
  static const cardNumber = MaskInputFormatter('#### #### #### #######');
  static const cardExpiry = MaskInputFormatter('##/##');

  int get _maxDigits => '#'.allMatches(mask).length;

  /// Aplica a máscara a um texto qualquer (só os dígitos são considerados).
  String apply(String value) {
    final digits = onlyDigits(value);
    final buffer = StringBuffer();
    var index = 0;
    for (final char in mask.split('')) {
      if (index >= digits.length) break;
      if (char == '#') {
        buffer.write(digits[index++]);
      } else {
        buffer.write(char);
      }
    }
    return buffer.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = onlyDigits(newValue.text);
    final limited = digits.length > _maxDigits
        ? digits.substring(0, _maxDigits)
        : digits;
    final text = apply(limited);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Remove tudo que não é dígito.
String onlyDigits(String value) => value.replaceAll(RegExp(r'\D'), '');
