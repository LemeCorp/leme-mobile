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

  test('lê a fatura do item: id, período previsto, lançamento e compra '
      'original, sem mexer no fuso dos dias', () {
    final transaction = OpenFinanceTransactionModel.fromJson(
      _json({
        'amount': 150,
        'creditCardMetadata': {
          'installmentNumber': 4,
          'totalInstallments': 10,
          'billId': 'bill-1',
          'billForecastDate': '2026-12',
          'billPostDate': '2026-11-04',
          'purchaseDate': '2026-08-15T03:00:00.000Z',
        },
      }),
    ).toEntity();

    expect(transaction.billId, 'bill-1');
    expect(transaction.billForecastDate, '2026-12');
    expect(transaction.billPostDate, DateTime(2026, 11, 4));
    expect(transaction.purchaseDate, DateTime(2026, 8, 15));
    expect(transaction.isInstallment, isTrue);
    expect(transaction.isLaterInstallment, isTrue);
  });

  test('sem metadados de fatura, os campos ficam nulos', () {
    final transaction = OpenFinanceTransactionModel.fromJson(
      _json({
        'amount': 10,
        'creditCardMetadata': {
          'billForecastDate': 'em breve',
          'billPostDate': '',
        },
      }),
    ).toEntity();

    expect(transaction.billId, isNull);
    expect(transaction.billForecastDate, isNull);
    expect(transaction.billPostDate, isNull);
    expect(transaction.isInstallment, isFalse);
  });

  test('parcela escrita na descrição ("4/5") vale quando o banco não manda '
      'os números', () {
    final fromDescription = OpenFinanceTransactionModel.fromJson(
      _json({
        'description': 'Shopee *Bahwolfcomimpe 4/5',
        'amount': 5.59,
        'operationType': 'PAGAMENTO',
        'status': 'PENDING',
        'creditCardMetadata': {'cardNumber': '8841'},
      }),
    ).toEntity();
    final fromMetadata = OpenFinanceTransactionModel.fromJson(
      _json({
        'description': 'Shopee *Bahwolfcomimpe 4/5',
        'amount': 5.59,
        'creditCardMetadata': {'installmentNumber': 2, 'totalInstallments': 3},
      }),
    ).toEntity();
    final notInstallment = OpenFinanceTransactionModel.fromJson(
      _json({'description': 'UBER 1/1', 'amount': 10}),
    ).toEntity();

    expect(fromDescription.installmentNumber, 4);
    expect(fromDescription.totalInstallments, 5);
    expect(fromDescription.isLaterInstallment, isTrue);
    expect(fromMetadata.installmentNumber, 2);
    expect(fromMetadata.totalInstallments, 3);
    expect(notInstallment.isInstallment, isFalse);
  });
}
