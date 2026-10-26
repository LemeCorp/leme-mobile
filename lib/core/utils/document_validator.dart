import '../formatters/mask_input_formatter.dart';

bool _allSame(String digits) => digits.split('').toSet().length == 1;

int _checkDigit(String digits, List<int> weights) {
  var sum = 0;
  for (var i = 0; i < weights.length; i++) {
    sum += int.parse(digits[i]) * weights[i];
  }
  final rest = sum % 11;
  return rest < 2 ? 0 : 11 - rest;
}

/// CPF com dígitos verificadores válidos.
bool isValidCpf(String value) {
  final digits = onlyDigits(value);
  if (digits.length != 11 || _allSame(digits)) return false;
  final first = _checkDigit(digits, [10, 9, 8, 7, 6, 5, 4, 3, 2]);
  final second = _checkDigit(digits, [11, 10, 9, 8, 7, 6, 5, 4, 3, 2]);
  return digits.endsWith('$first$second');
}

/// CNPJ com dígitos verificadores válidos.
bool isValidCnpj(String value) {
  final digits = onlyDigits(value);
  if (digits.length != 14 || _allSame(digits)) return false;
  final first = _checkDigit(digits, [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2]);
  final second = _checkDigit(digits, [6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2]);
  return digits.endsWith('$first$second');
}
