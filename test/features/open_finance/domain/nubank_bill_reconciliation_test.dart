import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_account.dart';
import 'package:finance_app_mobile/features/open_finance/domain/services/open_finance_expense_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';
import '../nubank_bill_fixture.dart';

final _card = fakeAccount(
  id: 'acc-nu',
  type: OpenFinanceAccountType.creditCard,
  number: '8841',
);

double _sum(Iterable<double> values) =>
    (values.fold(0.0, (sum, value) => sum + value) * 100).round() / 100;

void main() {
  final transactions = NubankBillFixture.transactions('acc-nu');
  final sign = OpenFinanceExpenseRules.cardPurchaseSign(transactions);
  final early = OpenFinanceExpenseRules.earlyPayments(
    transactions,
    previousBill: NubankBillFixture.previousBill,
  );

  test('de-para: cada linha do CSV vira o que a fatura do Nubank mostra', () {
    final byKind = <OpenFinanceCardItemKind, List<String>>{};
    for (final transaction in transactions) {
      final kind = OpenFinanceExpenseRules.cardItemKind(transaction, sign);
      byKind.putIfAbsent(kind, () => []).add(transaction.description);
    }

    expect(byKind[OpenFinanceCardItemKind.purchase], hasLength(43));
    // IOF cobrado e devolvido: tarifa, fora das despesas, os dois.
    expect(byKind[OpenFinanceCardItemKind.fee], hasLength(6));
    expect(byKind[OpenFinanceCardItemKind.refund], [
      'Estorno de compra (Loja)',
    ]);
    expect(byKind[OpenFinanceCardItemKind.payment], hasLength(3));
  });

  test('os pagamentos quitam a fatura anterior; o que passa dela (95 e '
      '150) abate desta', () {
    expect(early.values, unorderedEquals([95.0, 150.0]));
    expect(early.keys, isNot(contains('nu-30'))); // os 7.169,71
  });

  test('o total dos itens é a fatura atual do Nubank', () {
    final total = OpenFinanceExpenseRules.cardItemsTotal(
      transactions,
      earlyPayments: early,
    );

    expect(total, closeTo(NubankBillFixture.itemsTotal, 0.001));
    // O app do Nubank mostra 2 centavos a mais que a soma dos próprios itens.
    expect(
      (total - NubankBillFixture.currentBill).abs(),
      lessThanOrEqualTo(0.10),
    );
  });

  test('a soma dos gastos do mês é a fatura: compras, menos estorno e '
      'pagamentos antecipados (IOF e IOF de volta ficam de fora e se '
      'anulam)', () {
    final expenses = OpenFinanceExpenseRules.expensesFrom(
      account: _card,
      transactions: transactions,
      earlyPayments: early,
    );

    expect(expenses, hasLength(43 + 1 + 2));
    expect(
      _sum([for (final e in expenses) e.value]),
      NubankBillFixture.itemsTotal,
    );
    expect(
      [
        for (final e in expenses)
          if (e.value < 0) (e.description, e.value),
      ],
      unorderedEquals([
        ('Estorno de compra (Loja)', -86.98),
        ('Pagamento recebido', -95.0),
        ('Pagamento recebido', -150.0),
      ]),
    );
  });

  test('a estratégia: soma de tudo no período, devolvendo o pagamento da '
      'fatura anterior (o maior do período)', () {
    final all = _sum([
      for (final t in transactions)
        OpenFinanceExpenseRules.billAmount(
          t,
          OpenFinanceExpenseRules.cardItemKind(t, sign),
          sign,
        ),
    ]);
    expect(all, -1762.52);

    final settled = OpenFinanceExpenseRules.largestPayment(transactions);
    expect(settled, NubankBillFixture.previousBill);
    expect(_sum([all, settled!]), NubankBillFixture.itemsTotal);
    expect(
      OpenFinanceExpenseRules.cardItemsTotal(
        transactions,
        earlyPayments: OpenFinanceExpenseRules.earlyPayments(
          transactions,
          previousBill: settled,
        ),
      ),
      closeTo(NubankBillFixture.itemsTotal, 0.001),
    );
  });

  test('sem o total da fatura anterior, nenhum pagamento abate sozinho', () {
    final total = OpenFinanceExpenseRules.cardItemsTotal(transactions);

    expect(total, closeTo(NubankBillFixture.itemsTotal + 245, 0.001));
    expect(
      OpenFinanceExpenseRules.earlyPayments(transactions, previousBill: null),
      isEmpty,
    );
  });
}
