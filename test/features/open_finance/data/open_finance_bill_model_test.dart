import 'package:finance_app_mobile/features/open_finance/data/models/open_finance_bill_model.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _json(Map<String, dynamic> overrides) => {
  'id': 'bill-1',
  'dueDate': '2026-11-10T00:00:00.000Z',
  'totalAmount': 1083.31,
  'totalAmountCurrencyCode': 'BRL',
  ...overrides,
};

void main() {
  test('lê a fatura: vencimento e fechamento pelo dia em UTC', () {
    final bill = OpenFinanceBillModel.fromJson(
      _json({'billClosingDate': '2026-11-03T00:00:00.000Z'}),
    ).toEntity();

    expect(bill.id, 'bill-1');
    expect(bill.dueDate, DateTime(2026, 11, 10));
    expect(bill.closeDate, DateTime(2026, 11, 3));
    expect(bill.totalAmount, 1083.31);
    expect(bill.currencyCode, 'BRL');
  });

  test('data só com o dia não passa por UTC, senão viraria o dia anterior '
      'no Brasil', () {
    final bill = OpenFinanceBillModel.fromJson(
      _json({'dueDate': '2026-11-10', 'billClosingDate': '2026-11-03'}),
    ).toEntity();

    expect(bill.dueDate, DateTime(2026, 11, 10));
    expect(bill.closeDate, DateTime(2026, 11, 3));
  });

  test('sem data de fechamento (fatura aberta), fica nula', () {
    final bill = OpenFinanceBillModel.fromJson(_json({})).toEntity();

    expect(bill.closeDate, isNull);
  });

  test('soma os encargos (IOF, juros) da fatura', () {
    final bill = OpenFinanceBillModel.fromJson(
      _json({
        'financeCharges': [
          {'id': 'iof', 'type': 'IOF', 'amount': 3.12},
          {'id': 'juros', 'type': 'INTEREST', 'amount': 10.5},
        ],
      }),
    ).toEntity();

    expect(bill.financeCharges, closeTo(13.62, 0.001));
    expect(bill.minimumPayment, isNull);
  });

  test('sem id ou vencimento não passa', () {
    expect(
      () => OpenFinanceBillModel.fromJson({'dueDate': '2026-11-10'}),
      throwsFormatException,
    );
    expect(
      () => OpenFinanceBillModel.fromJson({'id': 'x', 'dueDate': 'hoje'}),
      throwsFormatException,
    );
  });
}
