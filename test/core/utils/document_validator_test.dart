import 'package:finance_app_mobile/core/utils/document_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CPF', () {
    expect(isValidCpf('123.456.789-09'), isTrue);
    expect(isValidCpf('529.982.247-25'), isTrue);
    expect(isValidCpf('123.456.789-00'), isFalse);
    expect(isValidCpf('111.111.111-11'), isFalse);
    expect(isValidCpf('1234'), isFalse);
  });

  test('CNPJ', () {
    expect(isValidCnpj('11.222.333/0001-81'), isTrue);
    expect(isValidCnpj('11.222.333/0001-82'), isFalse);
  });
}
