import 'package:finance_app_mobile/features/open_finance/data/models/open_finance_transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _json(Map<String, dynamic> overrides) => {
  'id': 'tx',
  'description': 'OPENAI *CHATGPT',
  'date': '2026-11-10T00:00:00.000Z',
  'type': 'DEBIT',
  ...overrides,
};

void main() {
  test('compra internacional: lê a moeda e o valor convertido', () {
    final transaction = OpenFinanceTransactionModel.fromJson(
      _json({
        'currencyCode': 'USD',
        'amount': 20.2,
        'amountInAccountCurrency': 117.38,
      }),
    ).toEntity();

    expect(transaction.currencyCode, 'USD');
    expect(transaction.amount, 20.2);
    expect(transaction.amountInAccountCurrency, 117.38);
    expect(transaction.accountAmount, 117.38);
  });

  test('o valor convertido segue o sinal do valor original', () {
    final transaction = OpenFinanceTransactionModel.fromJson(
      _json({'amount': -20.2, 'amountInAccountCurrency': 117.38}),
    ).toEntity();

    expect(transaction.accountAmount, -117.38);
  });

  test('em reais, sem valor convertido, vale o valor', () {
    final transaction = OpenFinanceTransactionModel.fromJson(
      _json({'currencyCode': 'BRL', 'amount': 42.9}),
    ).toEntity();

    expect(transaction.amountInAccountCurrency, isNull);
    expect(transaction.accountAmount, 42.9);
  });

  test('lê o tipo da operação (ex.: TARIFA)', () {
    final transaction = OpenFinanceTransactionModel.fromJson(
      _json({'amount': 9.9, 'operationType': 'TARIFA'}),
    ).toEntity();

    expect(transaction.operationType, 'TARIFA');
  });

  test('lê o cartão usado (virtual ou adicional)', () {
    final transaction = OpenFinanceTransactionModel.fromJson(
      _json({
        'amount': 19.9,
        'creditCardMetadata': {'cardNumber': '**** **** **** 5555'},
      }),
    ).toEntity();

    expect(transaction.cardNumber, '**** **** **** 5555');
    expect(transaction.cardDigits, '5555');
  });
}
