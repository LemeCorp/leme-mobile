import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_account.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_sync.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_transaction.dart';
import 'package:finance_app_mobile/features/open_finance/domain/repositories/open_finance_repository.dart';
import 'package:finance_app_mobile/features/open_finance/domain/usecases/sync_open_finance_expenses_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';
import '../nubank_bill_fixture.dart';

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

  test('cartão: a última fatura fechada, guardando o período dela', () async {
    sync = SyncOpenFinanceExpensesUseCase(
      openFinance,
      cards,
      expenses,
      closingDay: () async => 5,
      now: () => _now,
    );
    openFinance.transactions['acc-card'] = [
      _tx('c1', 42.9).copyWith(date: DateTime(2026, 10, 20)),
      _tx('c2', -500).copyWith(date: DateTime(2026, 11, 5)),
    ];
    enable('acc-card');

    final report = (await sync.execute()).getOrElse((f) => fail(f.message));

    // Sem fatura no Pluggy para conferir o total, a busca curta não basta
    // e é refeita com o recuo de 24 meses, por causa das parcelas. O
    // período da fatura é o que vale para a seleção e fica guardado.
    final requests = openFinance.transactionRequests;
    expect(requests, hasLength(2));
    expect(requests.first.$2, DateTime(2026, 10, 5));
    final (accountId, from, to) = requests.last;
    expect(accountId, 'acc-card');
    expect(from, DateTime(2024, 10, 6));
    expect(to, DateTime(2026, 11, 5));
    final account = report.of('acc-card')!;
    expect(account.from, DateTime(2026, 10, 6));
    expect(account.to, DateTime(2026, 11, 5));
    expect(account.found, 2);
    final saved = openFinance.syncSettings['acc-card']!;
    expect(saved.periodFrom, DateTime(2026, 10, 6));
    expect(saved.periodTo, DateTime(2026, 11, 5));
  });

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

  test('conta corrente busca só o ciclo, sem recuar', () async {
    sync = SyncOpenFinanceExpensesUseCase(
      openFinance,
      cards,
      expenses,
      closingDay: () async => 5,
      now: () => _now,
    );
    enable('acc-checking');

    await sync.execute();

    final (_, from, to) = openFinance.transactionRequests.single;
    expect(from, DateTime(2026, 11, 5));
    expect(to, DateTime(2026, 12, 5));
  });

  test('cartão: a parcela de uma compra antiga cobrada nesta fatura entra, '
      'no dia do fechamento', () async {
    sync = SyncOpenFinanceExpensesUseCase(
      openFinance,
      cards,
      expenses,
      closingDay: () async => 5,
      now: () => _now,
    );
    openFinance.transactions['acc-card'] = [
      _tx('c1', 42.9).copyWith(date: DateTime(2026, 10, 20)),
      OpenFinanceTransaction(
        id: 'parcela',
        accountId: 'acc-card',
        description: 'MAGALU',
        amount: 150,
        date: DateTime(2026, 8, 15),
        installmentNumber: 4,
        totalInstallments: 10,
        billPostDate: DateTime(2026, 10, 6),
      ),
      OpenFinanceTransaction(
        id: 'proxima',
        accountId: 'acc-card',
        description: 'MAGALU',
        amount: 150,
        date: DateTime(2026, 8, 15),
        installmentNumber: 5,
        totalInstallments: 10,
        billPostDate: DateTime(2026, 11, 6),
      ),
    ];
    enable('acc-card');

    final report = (await sync.execute()).getOrElse((f) => fail(f.message));

    expect(report.of('acc-card')?.found, 2);
    expect(report.of('acc-card')?.imported, 2);
    final byId = {for (final e in expenses.imported) e.externalId: e};
    expect(byId.keys, unorderedEquals(['c1', 'parcela']));
    expect(byId['c1']!.date, DateTime(2026, 11, 1));
    expect(byId['parcela']!.date, DateTime(2026, 11, 1));
    expect(byId['parcela']!.description, 'MAGALU (4/10)');
    expect(byId['parcela']!.value, 150);
    expect(byId['parcela']!.installments, 1);
  });

  group('fatura do cartão', () {
    final nubank = fakeAccount(
      id: 'acc-nu',
      itemId: 'item-nu',
      name: 'ultraviolet-black',
      type: OpenFinanceAccountType.creditCard,
      number: '8841',
      creditData: OpenFinanceCreditData(
        brand: 'MASTERCARD',
        balanceCloseDate: DateTime(2026, 11, 3),
        balanceDueDate: DateTime(2026, 11, 10),
      ),
    );

    OpenFinanceTransaction item(
      String id,
      DateTime date, {
      int? installment,
      int? installments,
    }) => OpenFinanceTransaction(
      id: id,
      accountId: 'acc-nu',
      description: 'Compra $id',
      amount: 100,
      date: date,
      operationType: 'PAGAMENTO',
      installmentNumber: installment,
      totalInstallments: installments,
    );

    setUp(() {
      openFinance.pluggyItems['item-nu'] = fakeBank(
        itemId: 'item-nu',
        name: 'Nubank',
        primaryColor: '820ad1',
        accounts: [nubank, _checking],
      );
      openFinance.transactions['acc-nu'] = [
        item('out', DateTime(2026, 10, 20)),
        item('nov', DateTime(2026, 11, 12)),
        // Parcela desta fatura (datada no fechamento dela) e a da próxima.
        item(
          'shopee-3',
          DateTime(2026, 11, 3),
          installment: 3,
          installments: 5,
        ),
        item(
          'shopee-4',
          DateTime(2026, 12, 3),
          installment: 4,
          installments: 5,
        ),
      ];
      // "Fechamento" do usuário no dia 1: não é o do cartão.
      sync = SyncOpenFinanceExpensesUseCase(
        openFinance,
        cards,
        expenses,
        closingDay: () async => 1,
        now: () => _now,
      );
      enable('acc-nu');
    });

    test(
      'segue o fechamento do cartão, não o do usuário: a fatura que '
      'fecha em 03/11 entra inteira em novembro; a de dezembro espera',
      () async {
        final report = (await sync.execute()).getOrElse((f) => fail(f.message));

        final (_, from, to) = openFinance.transactionRequests.last;
        expect(from, DateTime(2024, 10, 4));
        expect(to, DateTime(2026, 11, 3));
        final account = report.of('acc-nu')!;
        expect(account.from, DateTime(2026, 10, 4));
        expect(account.to, DateTime(2026, 11, 3));
        final byId = {for (final e in expenses.imported) e.externalId: e};
        expect(byId.keys, unorderedEquals(['out', 'shopee-3']));
        expect(byId['out']!.date, DateTime(2026, 11, 1));
        expect(byId['shopee-3']!.date, DateTime(2026, 11, 3));
      },
    );

    test('faturas que fecharam depois da última sincronização também '
        'entram, cada uma no mês dela', () async {
      openFinance.syncSettings['acc-nu'] = OpenFinanceSyncSettings(
        enabled: true,
        lastSyncAt: DateTime(2026, 9, 28),
      );
      openFinance.transactions['acc-nu']!.addAll([
        item('set', DateTime(2026, 9, 20)),
        item(
          'shopee-2',
          DateTime(2026, 10, 3),
          installment: 2,
          installments: 5,
        ),
      ]);

      final report = (await sync.execute()).getOrElse((f) => fail(f.message));

      final (_, from, _) = openFinance.transactionRequests.last;
      expect(from, DateTime(2024, 9, 4));
      expect(report.of('acc-nu')!.from, DateTime(2026, 10, 4));
      final byId = {for (final e in expenses.imported) e.externalId: e};
      expect(
        byId.keys,
        unorderedEquals(['out', 'shopee-3', 'set', 'shopee-2']),
      );
      expect(byId['set']!.date, DateTime(2026, 10, 1));
      expect(byId['shopee-2']!.date, DateTime(2026, 10, 3));
    });

    test('fatura aberta (fechamento 27, em 14/11): as compras desde 28/10 e '
        'as parcelas datadas em 28/10 entram em novembro', () async {
      final card27 = fakeAccount(
        id: 'acc-nu',
        itemId: 'item-nu',
        name: 'ultraviolet-black',
        type: OpenFinanceAccountType.creditCard,
        number: '8841',
        creditData: OpenFinanceCreditData(
          brand: 'MASTERCARD',
          balanceCloseDate: DateTime(2026, 11, 27),
          balanceDueDate: DateTime(2026, 12, 4),
        ),
      );
      openFinance.pluggyItems['item-nu'] = fakeBank(
        itemId: 'item-nu',
        name: 'Nubank',
        primaryColor: '820ad1',
        accounts: [card27],
      );
      openFinance.transactions['acc-nu'] = [
        item('lanchonete', DateTime(2026, 11, 14)),
        item(
          'temple',
          DateTime(2026, 10, 28),
          installment: 10,
          installments: 12,
        ),
        item(
          'shopee-3',
          DateTime(2026, 10, 28),
          installment: 3,
          installments: 5,
        ),
        item(
          'shopee-4',
          DateTime(2026, 12, 3),
          installment: 4,
          installments: 5,
        ),
        OpenFinanceTransaction(
          id: 'pagamento',
          accountId: 'acc-nu',
          description: 'Pagamento recebido',
          amount: -7169.71,
          date: DateTime(2026, 10, 28),
          operationType: 'PAGAMENTO_FATURA',
        ),
        item('passada', DateTime(2026, 10, 20)),
      ];

      final report = (await sync.execute()).getOrElse((f) => fail(f.message));

      final (_, from, to) = openFinance.transactionRequests.last;
      expect(from, DateTime(2024, 10, 28));
      expect(to, DateTime(2026, 11, 27));
      expect(report.of('acc-nu')!.found, 4);
      final byId = {for (final e in expenses.imported) e.externalId: e};
      expect(byId.keys, unorderedEquals(['lanchonete', 'temple', 'shopee-3']));
      expect(byId['lanchonete']!.date, DateTime(2026, 11, 14));
      expect(byId['temple']!.date, DateTime(2026, 11, 1));
      expect(byId['shopee-3']!.date, DateTime(2026, 11, 1));
    });

    // A fatura que vence 10/11 (fecha 03/11) e a seguinte, como o Pluggy
    // manda: o mês da fatura em cada item; a parcela datada no primeiro dia
    // da fatura, que é o dia do fechamento anterior (03/10).
    void billItems({List<OpenFinanceTransaction> extra = const []}) {
      OpenFinanceTransaction of(OpenFinanceTransaction t, String dueMonth) =>
          OpenFinanceTransaction(
            id: t.id,
            accountId: t.accountId,
            description: t.description,
            amount: t.amount,
            date: t.date,
            operationType: t.operationType,
            installmentNumber: t.installmentNumber,
            totalInstallments: t.totalInstallments,
            billForecastDate: dueMonth,
          );
      openFinance.transactions['acc-nu'] = [
        of(item('out', DateTime(2026, 10, 20)), '2026-11'),
        of(
          item(
            'shopee-3',
            DateTime(2026, 10, 3),
            installment: 3,
            installments: 5,
          ),
          '2026-11',
        ),
        of(item('nov', DateTime(2026, 11, 12)), '2026-12'),
        of(
          item(
            'shopee-4',
            DateTime(2026, 11, 3),
            installment: 4,
            installments: 5,
          ),
          '2026-12',
        ),
        ...extra,
      ];
    }

    test('com a fatura no Pluggy e o total batendo, a busca curta basta: do '
        'fechamento anterior ao desta', () async {
      billItems();
      // "out" + "shopee-3" somam 200: a fatura inteira está na busca curta.
      openFinance.bills['acc-nu'] = [
        fakeBill(
          id: 'fatura-nov',
          dueDate: DateTime(2026, 11, 10),
          closeDate: DateTime(2026, 11, 3),
          totalAmount: 200,
        ),
      ];

      final report = (await sync.execute()).getOrElse((f) => fail(f.message));

      final (_, from, to) = openFinance.transactionRequests.single;
      expect(from, DateTime(2026, 10, 2));
      expect(to, DateTime(2026, 11, 3));
      final account = report.of('acc-nu')!;
      expect(account.from, DateTime(2026, 10, 3));
      expect(account.to, DateTime(2026, 11, 2));
      expect(account.found, 2);
      expect(
        expenses.imported.map((e) => e.externalId),
        unorderedEquals(['out', 'shopee-3']),
      );
    });

    test('total diferente do da fatura: refaz com 24 meses e acha a '
        'parcela datada na compra, meses antes', () async {
      billItems(
        extra: [
          OpenFinanceTransaction(
            id: 'antiga',
            accountId: 'acc-nu',
            description: 'MAGALU',
            amount: 100,
            date: DateTime(2025, 12, 10),
            operationType: 'PAGAMENTO',
            installmentNumber: 11,
            totalInstallments: 24,
            billForecastDate: '2026-11',
            billPostDate: DateTime(2026, 10, 10),
          ),
        ],
      );
      openFinance.bills['acc-nu'] = [
        fakeBill(
          id: 'fatura-nov',
          dueDate: DateTime(2026, 11, 10),
          closeDate: DateTime(2026, 11, 3),
          totalAmount: 300,
        ),
      ];

      await sync.execute();

      expect(openFinance.transactionRequests, hasLength(2));
      expect(openFinance.transactionRequests.last.$2, DateTime(2024, 10, 3));
      expect(
        expenses.imported.map((e) => e.externalId),
        unorderedEquals(['out', 'shopee-3', 'antiga']),
      );
    });

    test('banco sem a data de fechamento na conta: o ciclo sai do '
        'histórico de faturas, não do "Fechamento" do usuário', () async {
      final semFechamento = fakeAccount(
        id: 'acc-nu',
        itemId: 'item-nu',
        name: 'ultraviolet-black',
        type: OpenFinanceAccountType.creditCard,
        number: '8841',
        creditData: const OpenFinanceCreditData(brand: 'MASTERCARD'),
      );
      openFinance.pluggyItems['item-nu'] = fakeBank(
        itemId: 'item-nu',
        name: 'Nubank',
        primaryColor: '820ad1',
        accounts: [semFechamento],
      );
      billItems();
      openFinance.bills['acc-nu'] = [
        fakeBill(
          id: 'fatura-nov',
          dueDate: DateTime(2026, 11, 10),
          closeDate: DateTime(2026, 11, 3),
          totalAmount: 200,
        ),
        fakeBill(
          id: 'fatura-out',
          dueDate: DateTime(2026, 10, 10),
          closeDate: DateTime(2026, 10, 3),
          totalAmount: 980,
        ),
      ];

      final report = (await sync.execute()).getOrElse((f) => fail(f.message));

      final account = report.of('acc-nu')!;
      expect(account.from, DateTime(2026, 10, 3));
      expect(account.to, DateTime(2026, 11, 2));
      expect(openFinance.transactionRequests, hasLength(1));
      expect(
        expenses.imported.map((e) => e.externalId),
        unorderedEquals(['out', 'shopee-3']),
      );
    });

    test('fatura aberta sem total no Pluggy: a busca curta basta quando uma '
        'parcela desta fatura veio nela', () async {
      billItems();
      // Só faturas antigas: a do mês ainda não fechou, e o saldo do cartão
      // (o limite usado) não serve para conferir.
      openFinance.bills['acc-nu'] = [
        fakeBill(
          id: 'fatura-out',
          dueDate: DateTime(2026, 10, 10),
          closeDate: DateTime(2026, 10, 3),
          totalAmount: 980,
        ),
      ];

      await sync.execute();

      expect(openFinance.transactionRequests, hasLength(1));
      expect(
        expenses.imported.map((e) => e.externalId),
        unorderedEquals(['out', 'shopee-3']),
      );
    });

    group('fatura real do Nubank (CSV de 04/12)', () {
      // Como o Pluggy manda de verdade: sem a data de fechamento na conta,
      // o vencimento é o da fatura anterior e o saldo é o limite usado.
      void nubankBill({bool previousBill = true, bool billIds = false}) {
        final nubank = fakeAccount(
          id: 'acc-nu',
          itemId: 'item-nu',
          name: 'ultraviolet-black',
          type: OpenFinanceAccountType.creditCard,
          number: '8841',
          balance: 9901.19,
          creditData: OpenFinanceCreditData(
            brand: 'MASTERCARD',
            balanceDueDate: DateTime(2026, 11, 4),
          ),
        );
        openFinance.pluggyItems['item-nu'] = fakeBank(
          itemId: 'item-nu',
          name: 'Nubank',
          primaryColor: '820ad1',
          accounts: [nubank],
        );
        // As faturas fechadas: fecham 7 dias antes do vencimento (dia 4).
        openFinance.bills['acc-nu'] = [
          fakeBill(
            id: 'fatura-set',
            dueDate: DateTime(2026, 10, 5),
            closeDate: DateTime(2026, 9, 27),
            totalAmount: 6584.50,
          ),
          if (previousBill)
            fakeBill(
              id: 'fatura-out',
              dueDate: DateTime(2026, 11, 4),
              closeDate: DateTime(2026, 10, 28),
              totalAmount: NubankBillFixture.previousBill,
            ),
        ];
        openFinance.transactions['acc-nu'] = [
          ...NubankBillFixture.transactions('acc-nu', billIds: billIds),
          // Da fatura anterior e da próxima: ficam de fora.
          item('passada', DateTime(2026, 10, 20)),
          item(
            'proxima',
            DateTime(2026, 12, 3),
            installment: 4,
            installments: 5,
          ),
        ];
      }

      double importedTotal() =>
          (expenses.imported.fold(0.0, (sum, e) => sum + e.value) * 100)
              .round() /
          100;

      test(
        'o período sai das faturas (fechou 28/10, fecha 27/11); uma busca '
        'de 27/10 a 27/11 basta e a soma das despesas é a fatura atual',
        () async {
          nubankBill();

          final report = (await sync.execute()).getOrElse(
            (f) => fail(f.message),
          );

          final (_, from, to) = openFinance.transactionRequests.single;
          expect(from, DateTime(2026, 10, 27));
          expect(to, DateTime(2026, 11, 27));
          final account = report.of('acc-nu')!;
          expect(account.from, DateTime(2026, 10, 28));
          expect(account.to, DateTime(2026, 11, 26));
          expect(account.synced, 46);
          expect(importedTotal(), NubankBillFixture.itemsTotal);
        },
      );

      test('o pagamento com o billId da fatura anterior não tira desta as '
          'parcelas com o billId dela', () async {
        nubankBill(billIds: true);

        await sync.execute();

        expect(openFinance.transactionRequests, hasLength(1));
        expect(expenses.imported, hasLength(46));
        expect(importedTotal(), NubankBillFixture.itemsTotal);
      });

      test('sem a fatura anterior no Pluggy, o maior pagamento do período é '
          'o que a quitou (os 7.169,71)', () async {
        nubankBill(previousBill: false);

        await sync.execute();

        expect(openFinance.transactionRequests, hasLength(1));
        expect(importedTotal(), NubankBillFixture.itemsTotal);
        expect([
          for (final e in expenses.imported)
            if (e.description == 'Pagamento recebido') e.value,
        ], unorderedEquals([-95.0, -150.0]));
      });
    });

    test('no máximo três faturas por vez', () async {
      openFinance.syncSettings['acc-nu'] = OpenFinanceSyncSettings(
        enabled: true,
        lastSyncAt: DateTime(2025, 1, 1),
      );

      await sync.execute();

      final (_, from, _) = openFinance.transactionRequests.last;
      expect(from, DateTime(2024, 8, 4));
    });
  });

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
