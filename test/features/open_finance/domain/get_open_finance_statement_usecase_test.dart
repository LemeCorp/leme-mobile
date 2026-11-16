import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_account.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_transaction.dart';
import 'package:finance_app_mobile/features/open_finance/domain/services/open_finance_expense_rules.dart';
import 'package:finance_app_mobile/features/open_finance/domain/usecases/get_open_finance_statement_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

final _card = fakeAccount(
  id: 'acc-card',
  name: 'ultraviolet-black',
  type: OpenFinanceAccountType.creditCard,
  number: '8841',
);

OpenFinanceTransaction _tx(
  String id,
  double amount,
  DateTime date, {
  String description = 'Compra',
  String? operation,
  String? card,
  double? converted,
  int? installment,
  int? installments,
}) => OpenFinanceTransaction(
  id: id,
  accountId: 'acc-card',
  description: description,
  amount: amount,
  amountInAccountCurrency: converted,
  date: date,
  operationType: operation,
  cardNumber: card,
  installmentNumber: installment,
  totalInstallments: installments,
);

void main() {
  late FakeOpenFinanceRepository repository;
  late GetOpenFinanceStatementUseCase getStatement;

  // Fechamento 5, em 14/11: a fatura de novembro vai de 06/10 a 05/11.
  setUp(() {
    repository = FakeOpenFinanceRepository(latency: Duration.zero)
      ..transactions['acc-card'] = [
        _tx('mercado', 300, DateTime(2026, 10, 8), operation: 'PAGAMENTO'),
        _tx(
          'uber',
          25.5,
          DateTime(2026, 10, 12),
          card: '5555',
          operation: 'PAGAMENTO',
        ),
        _tx(
          'chatgpt',
          20.2,
          DateTime(2026, 11, 1),
          card: '5555',
          converted: 117.38,
        ),
        _tx(
          'pagamento',
          -1000,
          DateTime(2026, 10, 6),
          description: 'Pagamento recebido',
        ),
        _tx('tarifa', 9.9, DateTime(2026, 10, 9), operation: 'TARIFA'),
      ];
    getStatement = GetOpenFinanceStatementUseCase(
      repository,
      closingDay: () async => 5,
      now: () => DateTime(2026, 11, 14),
    );
  });

  test('mostra a fatura do mês; sem fatura no Pluggy para conferir, '
      'refaz a busca com 24 meses para trás', () async {
    final statement = (await getStatement.execute(
      _card,
    )).getOrElse((f) => fail(f.message));

    expect(statement.from, DateTime(2026, 10, 6));
    expect(statement.to, DateTime(2026, 11, 5));
    expect(statement.fetchedFrom, DateTime(2024, 10, 6));
    expect(statement.billTotal, isNull);
    expect(repository.transactionRequests, hasLength(2));
    expect(repository.transactionRequests.first.$2, DateTime(2026, 10, 5));
    final (_, from, to) = repository.transactionRequests.last;
    expect(from, DateTime(2024, 10, 6));
    expect(to, DateTime(2026, 11, 5));
  });

  test('com a fatura no Pluggy e o total batendo, uma busca curta basta; '
      'o total oficial vai no statement', () async {
    repository.bills['acc-card'] = [
      fakeBill(
        id: 'fatura-nov',
        dueDate: DateTime(2026, 11, 10),
        closeDate: DateTime(2026, 11, 5),
        totalAmount: 452.78, // 300 + 25.5 + 117.38 + 9.9
      ),
    ];

    final statement = (await getStatement.execute(
      _card,
    )).getOrElse((f) => fail(f.message));

    expect(statement.billTotal, 452.78);
    expect(statement.total, closeTo(452.78, 0.001));
    // A fatura vai do fechamento anterior (05/10) à véspera do dela; a
    // busca, do dia antes ao dia do fechamento.
    expect(statement.from, DateTime(2026, 10, 5));
    expect(statement.to, DateTime(2026, 11, 4));
    final (_, from, to) = repository.transactionRequests.single;
    expect(from, DateTime(2026, 10, 4));
    expect(to, DateTime(2026, 11, 5));
    expect(statement.fetchedFrom, DateTime(2026, 10, 4));
  });

  test('cada item com o tipo, o cartão e o valor em reais, todos no mês do '
      'fechamento', () async {
    final statement = (await getStatement.execute(
      _card,
    )).getOrElse((f) => fail(f.message));

    final byId = {for (final i in statement.items) i.transaction.id: i};
    expect(byId.keys, hasLength(5));
    expect(byId['uber']!.isVirtualCard, isTrue);
    expect(byId['uber']!.cardDigits, '5555');
    expect(byId['mercado']!.isVirtualCard, isFalse);
    expect(byId['mercado']!.cardDigits, '8841');
    expect(byId['chatgpt']!.value, 117.38);
    expect(byId['chatgpt']!.transaction.date, DateTime(2026, 11, 1));
    expect(byId['mercado']!.transaction.date, DateTime(2026, 11, 1));
    expect(byId['pagamento']!.kind, OpenFinanceCardItemKind.payment);
    expect(byId['tarifa']!.kind, OpenFinanceCardItemKind.fee);
    expect(byId['mercado']!.kind, OpenFinanceCardItemKind.purchase);
    expect(byId['uber']!.kind, OpenFinanceCardItemKind.purchase);
  });

  test('totais: o pagamento da fatura anterior fica fora do total', () async {
    final statement = (await getStatement.execute(
      _card,
    )).getOrElse((f) => fail(f.message));

    expect(statement.purchases, closeTo(300 + 25.5 + 117.38, 0.001));
    expect(statement.fees, 9.9);
    expect(statement.payments, 1000);
    expect(statement.refunds, 0);
    expect(statement.total, closeTo(442.88 + 9.9, 0.001));
  });

  test('o ciclo é o do fechamento do cartão, quando o banco informa: a '
      'parcela datada no fechamento entra, a da próxima fatura não', () async {
    final nubank = fakeAccount(
      id: 'acc-card',
      name: 'ultraviolet-black',
      type: OpenFinanceAccountType.creditCard,
      number: '8841',
      creditData: OpenFinanceCreditData(
        balanceCloseDate: DateTime(2026, 11, 3),
      ),
    );
    repository.transactions['acc-card'] = [
      _tx('compra', 200, DateTime(2026, 10, 8)),
      _tx(
        'shopee',
        5.59,
        DateTime(2026, 11, 3),
        description: 'Shopee *Loja 3/5',
        installment: 3,
        installments: 5,
      ),
      _tx(
        'proxima',
        5.59,
        DateTime(2026, 12, 3),
        description: 'Shopee *Loja 4/5',
        installment: 4,
        installments: 5,
      ),
      _tx('aberta', 50, DateTime(2026, 11, 12)),
    ];

    final statement = (await getStatement.execute(
      nubank,
    )).getOrElse((f) => fail(f.message));

    expect(statement.from, DateTime(2026, 10, 4));
    expect(statement.to, DateTime(2026, 11, 3));
    expect(
      statement.items.map((i) => i.transaction.id),
      unorderedEquals(['compra', 'shopee']),
    );
    final shopee = statement.items.singleWhere(
      (i) => i.transaction.id == 'shopee',
    );
    expect(shopee.transaction.date, DateTime(2026, 11, 3));
    expect(shopee.description, 'Shopee *Loja 3/5');
    expect(statement.purchases, closeTo(205.59, 0.001));
    // A busca vai até o fechamento: a parcela da próxima fatura e a
    // compra de 12/11 (fatura aberta) nem são buscadas.
    expect(statement.leftOutInstallments, isEmpty);
    expect(statement.fetched, hasLength(2));
  });

  test('estorno abate do total', () async {
    repository.transactions['acc-card'] = [
      _tx('compra', 200, DateTime(2026, 10, 8)),
      _tx('estorno', -50, DateTime(2026, 10, 9), description: 'Estorno - Loja'),
    ];

    final statement = (await getStatement.execute(
      _card,
    )).getOrElse((f) => fail(f.message));

    expect(statement.refunds, 50);
    expect(statement.total, 150);
  });
}
