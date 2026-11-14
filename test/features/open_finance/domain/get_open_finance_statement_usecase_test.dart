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
  int day, {
  String description = 'Compra',
  String? operation,
  String? card,
  double? converted,
}) => OpenFinanceTransaction(
  id: id,
  accountId: 'acc-card',
  description: description,
  amount: amount,
  amountInAccountCurrency: converted,
  date: DateTime(2026, 11, day),
  operationType: operation,
  cardNumber: card,
);

void main() {
  late FakeOpenFinanceRepository repository;
  late GetOpenFinanceStatementUseCase getStatement;

  setUp(() {
    repository = FakeOpenFinanceRepository(latency: Duration.zero)
      ..transactions['acc-card'] = [
        _tx('mercado', 300, 8, operation: 'PAGAMENTO'),
        _tx('uber', 25.5, 12, card: '5555', operation: 'PAGAMENTO'),
        _tx('chatgpt', 20.2, 10, card: '5555', converted: 117.38),
        _tx('pagamento', -1000, 6, description: 'Pagamento recebido'),
        _tx('tarifa', 9.9, 9, operation: 'TARIFA'),
      ];
    getStatement = GetOpenFinanceStatementUseCase(
      repository,
      closingDay: () async => 5,
      now: () => DateTime(2026, 11, 14),
    );
  });

  test('busca o mesmo período da sincronização', () async {
    final statement = (await getStatement.execute(
      _card,
    )).getOrElse((f) => fail(f.message));

    expect(statement.from, DateTime(2026, 11, 5));
    expect(statement.to, DateTime(2026, 12, 5));
  });

  test('cada item com o tipo, o cartão e o valor em reais, do mais '
      'recente ao mais antigo', () async {
    final statement = (await getStatement.execute(
      _card,
    )).getOrElse((f) => fail(f.message));

    expect(statement.items.map((i) => i.transaction.id), [
      'uber',
      'chatgpt',
      'tarifa',
      'mercado',
      'pagamento',
    ]);
    final byId = {for (final i in statement.items) i.transaction.id: i};
    expect(byId['uber']!.isVirtualCard, isTrue);
    expect(byId['uber']!.cardDigits, '5555');
    expect(byId['mercado']!.isVirtualCard, isFalse);
    expect(byId['mercado']!.cardDigits, '8841');
    expect(byId['chatgpt']!.value, 117.38);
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

  test('estorno abate do total', () async {
    repository.transactions['acc-card'] = [
      _tx('compra', 200, 8),
      _tx('estorno', -50, 9, description: 'Estorno - Loja'),
    ];

    final statement = (await getStatement.execute(
      _card,
    )).getOrElse((f) => fail(f.message));

    expect(statement.refunds, 50);
    expect(statement.total, 150);
  });
}
