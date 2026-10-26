import 'package:finance_app_mobile/features/plans/presentation/widgets/card_form.dart';
import 'package:finance_app_mobile/features/plans/presentation/widgets/card_widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Luhn aceita números válidos e recusa erros de digitação', () {
    expect(isValidCardNumber('4242424242424242'), isTrue);
    expect(isValidCardNumber('5555555555554444'), isTrue);
    expect(isValidCardNumber('4242424242424241'), isFalse);
    expect(isValidCardNumber('4242'), isFalse);
  });

  test('validade MM/AA', () {
    final now = DateTime(2026, 10, 26);
    expect(parseCardExpiry('08/29', now: now), (8, 2029));
    expect(parseCardExpiry('10/26', now: now), (10, 2026));
    expect(parseCardExpiry('09/26', now: now), isNull);
    expect(parseCardExpiry('13/29', now: now), isNull);
  });

  test('bandeira pelos primeiros dígitos', () {
    expect(detectCardBrand('4242'), 'VISA');
    expect(detectCardBrand('5555'), 'MASTERCARD');
    expect(detectCardBrand('3782'), 'AMEX');
    expect(detectCardBrand('5067'), 'ELO');
    expect(detectCardBrand(''), '');
  });
}
