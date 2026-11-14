import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_account.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_sync.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_transaction.dart';
import 'package:finance_app_mobile/features/open_finance/domain/repositories/open_finance_repository.dart';
import 'package:finance_app_mobile/features/open_finance/domain/usecases/sync_open_finance_expenses_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

final _now = DateTime(2026, 11, 14, 10, 30);

final _cardAccount = fakeAccount(
  id: 'acc-card',
  itemId: 'item-nu',
  name: 'ultraviolet-black',
  type: OpenFinanceAccountType.creditCard,
  number: '8841',
  creditData: const OpenFinanceCreditData(brand: 'MASTERCARD'),
);

final _checking = fakeAccount(
  id: 'acc-checking',
  itemId: 'item-nu',
  name: 'Nu Pagamentos S.A. - Instituição de Pagamento',
);

final _savings = fakeAccount(
  id: 'acc-savings',
  itemId: 'item-nu',
  type: OpenFinanceAccountType.savings,
);

OpenFinanceTransaction _tx(String id, double amount, [String? operation]) =>
    OpenFinanceTransaction(
      id: id,
      accountId: 'x',
      description: 'Gasto $id',
      amount: amount,
      date: DateTime(2026, 11, 10),
      operationType: operation,
    );

void main() {
  late FakeOpenFinanceRepository openFinance;
  late FakeCardRepository cards;
  late FakeExpensesRepository expenses;
  late SyncOpenFinanceExpensesUseCase sync;

  setUp(() {
    openFinance =
        FakeOpenFinanceRepository(
            pluggyItems: {
              'item-nu': fakeBank(
                itemId: 'item-nu',
                name: 'Nubank',
                primaryColor: '820ad1',
                accounts: [_cardAccount, _checking, _savings],
              ),
            },
            linked: ['item-nu'],
            latency: Duration.zero,
          )
          ..transactions['acc-card'] = [_tx('c1', 42.9), _tx('c2', -500)]
          ..transactions['acc-checking'] = [
            _tx('k1', -35, 'PIX'),
            _tx('k2', -9812.56, 'PAGAMENTO_FATURA'),
          ];
    cards = FakeCardRepository();
    expenses = FakeExpensesRepository();
    sync = SyncOpenFinanceExpensesUseCase(
      openFinance,
      cards,
      expenses,
      now: () => _now,
    );
  });

  void enable(String accountId) => openFinance.syncSettings[accountId] =
      const OpenFinanceSyncSettings(enabled: true);

  test('sem conta ligada, não vai ao Pluggy', () async {
    final report = (await sync.execute()).getOrElse((f) => fail(f.message));

    expect(report.accounts, isEmpty);
    expect(openFinance.loads, 0);
    expect(openFinance.transactionRequests, isEmpty);
  });

  test(
    'busca do fechamento deste mês ao do próximo e guarda o período',
    () async {
      sync = SyncOpenFinanceExpensesUseCase(
        openFinance,
        cards,
        expenses,
        closingDay: () async => 5,
        now: () => _now,
      );
      enable('acc-card');

      final report = (await sync.execute()).getOrElse((f) => fail(f.message));

      final (accountId, from, to) = openFinance.transactionRequests.single;
      expect(accountId, 'acc-card');
      expect(from, DateTime(2026, 11, 5));
      expect(to, DateTime(2026, 12, 5));
      final account = report.of('acc-card')!;
      expect(account.from, DateTime(2026, 11, 5));
      expect(account.to, DateTime(2026, 12, 5));
      expect(account.found, 2);
      final saved = openFinance.syncSettings['acc-card']!;
      expect(saved.periodFrom, DateTime(2026, 11, 5));
      expect(saved.periodTo, DateTime(2026, 12, 5));
    },
  );

  test('sem fechamento configurado, busca o mês inteiro', () async {
    enable('acc-checking');

    await sync.execute();

    final (_, from, to) = openFinance.transactionRequests.single;
    expect(from, DateTime(2026, 11));
    expect(to, DateTime(2026, 11, 30));
  });

  test('cartão já cadastrado no Leme (mesmo final): só vincula', () async {
    cards.cards.add(
      fakeCard(id: 'leme-card', finalNumero: '8841', nome: 'Roxinho'),
    );
    enable('acc-card');

    final report = (await sync.execute()).getOrElse((f) => fail(f.message));

    expect(cards.created, isEmpty);
    expect(expenses.imported.single.externalId, 'c1');
    expect(expenses.imported.single.cardId, 'leme-card');
    expect(report.of('acc-card')?.imported, 1);
    final saved = openFinance.syncSettings['acc-card']!;
    expect(saved.cardId, 'leme-card');
    expect(saved.cardName, 'Roxinho');
    expect(saved.lastSyncAt, _now);
    expect(saved.lastImported, 1);
  });

  test('cartão que o Leme não tem: cadastra e vincula', () async {
    cards.cards.add(fakeCard(id: 'outro', finalNumero: '1234'));
    enable('acc-card');

    await sync.execute();

    final created = cards.created.single;
    expect(created.finalNumero, '8841');
    expect(created.nome, 'Ultraviolet Black');
    expect(created.emissora, 'NUBANK');
    expect(expenses.imported.single.cardId, created.id);
  });

  test(
    'prefere o cartão ativo quando há mais de um com o mesmo final',
    () async {
      cards.cards.addAll([
        fakeCard(id: 'antigo', finalNumero: '8841', ativo: false),
        fakeCard(id: 'atual', finalNumero: '8841'),
      ]);
      enable('acc-card');

      await sync.execute();

      expect(expenses.imported.single.cardId, 'atual');
    },
  );

  test(
    'limite de cartões do plano: avisa e não importa nada da conta',
    () async {
      cards.createFailure = 'Você chegou ao limite de 1 cartões do plano Free.';
      enable('acc-card');
      enable('acc-checking');

      final report = (await sync.execute()).getOrElse((f) => fail(f.message));

      expect(report.of('acc-card')?.error, contains('limite de 1 cartões'));
      expect(expenses.imported.map((e) => e.externalId), ['k1']);
      expect(openFinance.syncSettings['acc-card']!.lastSyncAt, isNull);
    },
  );

  test('conta corrente: entra o Pix, não o pagamento da fatura', () async {
    enable('acc-checking');

    await sync.execute();

    expect(expenses.imported.single.externalId, 'k1');
    expect(expenses.imported.single.paymentMethod, 'PIX');
    expect(expenses.imported.single.cardId, isNull);
    expect(cards.created, isEmpty);
  });

  test('rodar de novo não duplica', () async {
    enable('acc-checking');
    await sync.execute();

    final again = (await sync.execute()).getOrElse((f) => fail(f.message));

    expect(again.imported, 0);
    expect(expenses.imported, hasLength(1));
    expect(openFinance.syncSettings['acc-checking']!.lastImported, 0);
  });

  test('só a conta pedida, quando informada', () async {
    enable('acc-card');
    enable('acc-checking');

    final report = (await sync.execute(
      accountId: 'acc-checking',
    )).getOrElse((f) => fail(f.message));

    expect(report.accounts.map((a) => a.accountId), ['acc-checking']);
  });

  test('poupança não sincroniza, mesmo marcada', () async {
    enable('acc-savings');

    final report = (await sync.execute()).getOrElse((f) => fail(f.message));

    expect(report.accounts, isEmpty);
    expect(openFinance.transactionRequests, isEmpty);
  });

  test('sessão do Open Finance expirada: devolve o erro para a tela', () async {
    enable('acc-checking');
    openFinance.rejectSession = true;

    final result = await sync.execute();

    expect(
      result.getLeft().toNullable()?.code,
      OpenFinanceRepository.sessionExpiredCode,
    );
  });

  group('cartões virtuais', () {
    OpenFinanceTransaction purchase(String id, double amount, [String? card]) =>
        OpenFinanceTransaction(
          id: id,
          accountId: 'acc-card',
          description: 'Compra $id',
          amount: amount,
          date: DateTime(2026, 11, 10),
          // Como o Open Finance manda as compras.
          operationType: 'PAGAMENTO',
          cardNumber: card,
        );

    setUp(() {
      openFinance.transactions['acc-card'] = [
        purchase('fisico', 42.9),
        purchase('virtual-1', 19.9, '5555'),
        purchase('virtual-2', 10, '**** 5555'),
      ];
      cards.cards.add(
        fakeCard(id: 'fisico-leme', finalNumero: '8841', nome: 'Roxinho'),
      );
      enable('acc-card');
    });

    test('cada compra vai para o cartão em que foi feita; o virtual é '
        'cadastrado', () async {
      await sync.execute();

      final virtual = cards.created.single;
      expect(virtual.finalNumero, '5555');
      expect(virtual.nome, 'Ultraviolet Black virtual');
      expect(virtual.limiteDisponivel, 0);
      final cardOf = {
        for (final expense in expenses.imported)
          expense.externalId: expense.cardId,
      };
      expect(cardOf, {
        'fisico': 'fisico-leme',
        'virtual-1': virtual.id,
        'virtual-2': virtual.id,
      });
      final saved = openFinance.syncSettings['acc-card']!;
      expect(saved.cardId, 'fisico-leme');
      expect(saved.linkedCards, [
        'Roxinho •••• 8841',
        'Ultraviolet Black virtual •••• 5555',
      ]);
    });

    test('virtual já cadastrado no Leme: só vincula', () async {
      cards.cards.add(fakeCard(id: 'virtual-leme', finalNumero: '5555'));

      await sync.execute();

      expect(cards.created, isEmpty);
      expect(
        expenses.imported
            .where((e) => e.externalId.startsWith('virtual'))
            .map((e) => e.cardId),
        everyElement('virtual-leme'),
      );
    });

    test(
      'todas as compras entram, com o pagamento da fatura de fora',
      () async {
        openFinance.transactions['acc-card']!.add(
          OpenFinanceTransaction(
            id: 'fatura',
            accountId: 'acc-card',
            description: 'Pagamento recebido',
            amount: -1200,
            date: DateTime(2026, 11, 6),
            operationType: 'PAGAMENTO_FATURA',
          ),
        );

        final report = (await sync.execute()).getOrElse((f) => fail(f.message));

        expect(report.of('acc-card')?.found, 4);
        expect(report.of('acc-card')?.imported, 3);
        expect(
          expenses.imported.map((e) => e.externalId),
          containsAll(['fisico', 'virtual-1', 'virtual-2']),
        );
        expect(
          expenses.imported.map((e) => e.externalId),
          isNot(contains('fatura')),
        );
      },
    );

    test('sincronizar de novo não cadastra o virtual outra vez', () async {
      await sync.execute();
      await sync.execute();

      expect(cards.created, hasLength(1));
    });
  });
}
