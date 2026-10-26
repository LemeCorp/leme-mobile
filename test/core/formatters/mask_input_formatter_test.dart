import 'package:finance_app_mobile/core/formatters/mask_input_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

TextEditingValue _type(MaskInputFormatter formatter, String text) => formatter
    .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text));

void main() {
  test('aplica as máscaras de CPF, CEP, celular e validade', () {
    expect(MaskInputFormatter.cpf.apply('12345678909'), '123.456.789-09');
    expect(MaskInputFormatter.cep.apply('01310100'), '01310-100');
    expect(MaskInputFormatter.phone.apply('11999998888'), '(11) 99999-8888');
    expect(MaskInputFormatter.cardExpiry.apply('0829'), '08/29');
  });

  test('ignora letras e limita a quantidade de dígitos', () {
    expect(
      _type(MaskInputFormatter.cpf, '123abc456789099999').text,
      '123.456.789-09',
    );
    expect(
      _type(MaskInputFormatter.cardNumber, '4242424242424242').text,
      '4242 4242 4242 4242',
    );
  });

  test('onlyDigits remove a pontuação', () {
    expect(onlyDigits('(11) 9 9999-8888'), '11999998888');
  });
}
