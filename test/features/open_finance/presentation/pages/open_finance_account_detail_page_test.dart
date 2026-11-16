import 'package:finance_app_mobile/core/formatters/display_formatters.dart';
import 'package:finance_app_mobile/core/theme/app_theme.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_account.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_bank.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_statement.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_sync.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/pages/open_finance_account_detail_page.dart';
import 'package:finance_app_mobile/features/open_finance/presentation/widgets/open_finance_credit_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../../fakes.dart';

final _credit = fakeAccount(
  id: 'acc-credit',
  name: 'Mastercard Black',
  type: OpenFinanceAccountType.creditCard,
  number: '4321',
  balance: 830.1,
  owner: 'Lucas Teste',
  creditData: OpenFinanceCreditData(
    brand: 'MASTERCARD',
    level: 'BLACK',
    creditLimit: 5000,
    availableCreditLimit: 4169.9,
    usedCreditLimit: 830.1,
    minimumPayment: 124.52,
    balanceCloseDate: DateTime(2026, 11, 3),
    balanceDueDate: DateTime(2026, 11, 10),
    status: 'ACTIVE',
    holderType: 'MAIN',
  ),
  raw: const {'id': 'acc-credit', 'subtype': 'CREDIT_CARD'},
);

final _checking = fakeAccount(
  id: 'acc-checking',
  name: 'Conta Corrente',
  marketingName: 'NuConta',
  number: '1234567-8',
  balance: 1520.75,
  bankData: const OpenFinanceBankData(
    transferNumber: '0001/1234567-8',
    closingBalance: 1400,
    overdraftContractedLimit: 500,
  ),
);

OpenFinanceBank _bankWith(OpenFinanceAccount account) => fakeBank(
  itemId: 'item-1',
  name: 'Nubank',
  primaryColor: '820ad1',
  accounts: [account],
);

void main() {
  late FakeOpenFinanceRepository repository;

  setUp(() {
    repository = FakeOpenFinanceRepository(
      pluggyItems: {
        'item-1': fakeBank(
          itemId: 'item-1',
          name: 'Nubank',
          primaryColor: '820ad1',
          accounts: [_credit, _checking],
        ),
      },
      linked: ['item-1'],
      latency: Duration.zero,
    );
    registerOpenFinance(repository);
  });

  tearDown(() => GetIt.instance.reset());

  Future<void> pumpDetail(
    WidgetTester tester,
    OpenFinanceAccount account,
  ) async {
    tester.view
      ..physicalSize = const Size(420, 3200)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: OpenFinanceAccountDetailPage(
          bank: _bankWith(account),
          account: account,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('cartão de crédito', () {
    testWidgets('desenha o cartão com bandeira, nível, final e titular', (
      tester,
    ) async {
      await pumpDetail(tester, _credit);

      final card = find.byType(OpenFinanceCreditCard);
      expect(card, findsOneWidget);
      for (final text in [
        'Nubank',
        'BLACK',
        '••••  ••••  ••••  4321',
        'LUCAS TESTE',
        'Mastercard',
      ]) {
        expect(
          find.descendant(of: card, matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }
    });

    testWidgets('mostra fatura, datas e o uso do limite', (tester) async {
      await pumpDetail(tester, _credit);

      expect(find.text('Fatura atual'), findsOneWidget);
      expect(find.text(formatMoney(830.1)), findsWidgets);
      expect(find.text('Pagamento mínimo'), findsOneWidget);
      expect(find.text(formatMoney(124.52)), findsOneWidget);
      expect(find.text('03/11/2026'), findsOneWidget);
      expect(find.text('10/11/2026'), findsOneWidget);
      expect(find.text('17% usado'), findsOneWidget);
      expect(find.text(formatMoney(4169.9)), findsOneWidget);
      expect(find.text(formatMoney(5000)), findsOneWidget);
    });

    testWidgets('a ficha traz os dados do cartão e da conexão', (tester) async {
      await pumpDetail(tester, _credit);

      for (final (label, value) in [
        ('Bandeira', 'MASTERCARD'),
        ('Nível', 'BLACK'),
        ('Situação do cartão', 'Ativo'),
        ('Titularidade', 'Titular'),
        ('Nome do titular', 'Lucas Teste'),
        ('ID da conta', 'acc-credit'),
        ('Instituição', 'Nubank'),
        ('ID do banco vinculado', 'item-1'),
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
        expect(find.text(value), findsWidgets, reason: value);
      }
    });

    testWidgets('a resposta do Pluggy abre com o JSON da conta', (
      tester,
    ) async {
      await pumpDetail(tester, _credit);

      expect(find.textContaining('"subtype"'), findsNothing);

      await tester.tap(find.text('Resposta do Pluggy'));
      await tester.pumpAndSettle();

      expect(find.textContaining('"subtype": "CREDIT_CARD"'), findsOneWidget);
    });
  });

  group('conta bancária', () {
    testWidgets('destaca o saldo e mostra os dados bancários', (tester) async {
      await pumpDetail(tester, _checking);

      expect(find.byType(OpenFinanceCreditCard), findsNothing);
      expect(find.text('Saldo disponível'), findsOneWidget);
      expect(find.text(formatMoney(1520.75)), findsOneWidget);
      expect(find.text('Ag./conta 0001/1234567-8'), findsOneWidget);
      expect(find.text('Conta bancária'), findsOneWidget);
      expect(find.text('Saldo de fechamento'), findsOneWidget);
      expect(find.text(formatMoney(1400)), findsOneWidget);
      expect(find.text('Cheque especial contratado'), findsOneWidget);
      expect(find.text('Nome comercial'), findsOneWidget);
      expect(find.text('Fatura atual'), findsNothing);
    });
  });

  testWidgets('tocar num ID copia o valor', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pumpDetail(tester, _checking);

    await tester.tap(find.text('acc-checking'));
    await tester.pumpAndSettle();

    expect(copied, 'acc-checking');
    expect(find.text('ID da conta copiado'), findsOneWidget);
  });

  group('configurações: sincronizar gastos do mês', () {
    Finder switchOf() => find.descendant(
      of: find.ancestor(
        of: find.text('Sincronizar gastos do mês'),
        matching: find.byType(InkWell),
      ),
      matching: find.byType(Switch),
    );

    testWidgets('começa desligada no cartão', (tester) async {
      await pumpDetail(tester, _credit);

      expect(find.text('Configurações'), findsOneWidget);
      expect(tester.widget<Switch>(switchOf()).value, isFalse);
      expect(find.text('Sincronizar agora'), findsNothing);
    });

    testWidgets('ligar já sincroniza, mostra o cartão ligado e quantos '
        'entraram', (tester) async {
      repository.syncResults['acc-credit'] = OpenFinanceAccountSync(
        accountId: 'acc-credit',
        imported: 1,
        synced: 1,
        found: 1,
        from: DateTime(2026, 10, 6),
        to: DateTime(2026, 11, 5),
      );
      repository.syncedSettings['acc-credit'] = const OpenFinanceSyncSettings(
        cardId: 'card-1',
        cardName: 'Mastercard Black',
        linkedCards: ['Mastercard Black •••• 4321'],
      );
      await pumpDetail(tester, _credit);

      await tester.tap(find.text('Sincronizar gastos do mês'));
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(switchOf()).value, isTrue);
      expect(
        find.text('1 gasto sincronizado · 1 novo ou atualizado'),
        findsOneWidget,
      );
      expect(repository.syncRequests, ['acc-credit']);
      expect(find.text('Cartão no Leme'), findsOneWidget);
      expect(find.text('Mastercard Black •••• 4321'), findsOneWidget);
      expect(find.textContaining(RegExp(r'· 1 novo$')), findsOneWidget);
      expect(find.text('Período'), findsOneWidget);
      expect(find.text('06/10 a 05/11'), findsOneWidget);
      expect(repository.syncSettings['acc-credit']!.enabled, isTrue);
    });

    testWidgets('gasto que já estava lá: sincronizado, nenhum novo', (
      tester,
    ) async {
      repository.syncSettings['acc-credit'] = const OpenFinanceSyncSettings(
        enabled: true,
      );
      repository.syncResults['acc-credit'] = const OpenFinanceAccountSync(
        accountId: 'acc-credit',
        synced: 1,
        found: 1,
      );
      await pumpDetail(tester, _credit);

      await tester.tap(find.text('Sincronizar agora'));
      await tester.pumpAndSettle();

      expect(find.text('1 gasto sincronizado · nenhum novo'), findsOneWidget);
    });

    testWidgets('sem gasto no período, diz o período buscado e quanto o '
        'Pluggy devolveu', (tester) async {
      repository.syncSettings['acc-credit'] = const OpenFinanceSyncSettings(
        enabled: true,
      );
      repository.syncResults['acc-credit'] = OpenFinanceAccountSync(
        accountId: 'acc-credit',
        found: 1,
        from: DateTime(2026, 10, 4),
        to: DateTime(2026, 11, 3),
      );
      await pumpDetail(tester, _credit);

      await tester.tap(find.text('Sincronizar agora'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Nenhum gasto novo de 04/10 a 03/11 · 1 transação no Pluggy',
        ),
        findsOneWidget,
      );
    });

    testWidgets('desligar avisa que os gastos que entraram continuam', (
      tester,
    ) async {
      repository.syncSettings['acc-credit'] = const OpenFinanceSyncSettings(
        enabled: true,
      );
      await pumpDetail(tester, _credit);

      await tester.tap(find.text('Sincronizar gastos do mês'));
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(switchOf()).value, isFalse);
      expect(
        find.text(
          'Sincronização desligada. Os gastos que já entraram continuam.',
        ),
        findsOneWidget,
      );
      expect(repository.syncSettings['acc-credit']!.enabled, isFalse);
      expect(repository.syncRequests, isEmpty);
    });

    testWidgets('limite de cartões do plano aparece como erro', (tester) async {
      repository.syncResults['acc-credit'] = const OpenFinanceAccountSync(
        accountId: 'acc-credit',
        error: 'Você chegou ao limite de 1 cartões do plano Free.',
      );
      await pumpDetail(tester, _credit);

      await tester.tap(find.text('Sincronizar gastos do mês'));
      await tester.pumpAndSettle();

      expect(
        find.text('Você chegou ao limite de 1 cartões do plano Free.'),
        findsWidgets,
      );
    });

    testWidgets('a conta corrente também tem a configuração', (tester) async {
      await pumpDetail(tester, _checking);

      expect(find.text('Sincronizar gastos do mês'), findsOneWidget);
      expect(find.textContaining('Pix, boleto e débito'), findsOneWidget);
    });

    testWidgets('a poupança não tem', (tester) async {
      await pumpDetail(
        tester,
        fakeAccount(id: 'savings', type: OpenFinanceAccountType.savings),
      );

      expect(find.text('Sincronizar gastos do mês'), findsNothing);
    });
  });

  group('itens da fatura', () {
    testWidgets('destrincha a fatura: cada item e de qual cartão veio', (
      tester,
    ) async {
      repository.statements['acc-credit'] = fakeStatement([
        fakeItem('mercado', 800, description: 'SUPERMERCADO'),
        fakeItem(
          'uber',
          30.1,
          description: 'UBER *TRIP',
          cardDigits: '5555',
          isVirtualCard: true,
        ),
      ]);

      await pumpDetail(tester, _credit);

      expect(find.text('Itens da fatura do mês'), findsOneWidget);
      expect(find.text('SUPERMERCADO'), findsOneWidget);
      expect(find.text('UBER *TRIP'), findsOneWidget);
      expect(find.textContaining('virtual •••• 5555'), findsOneWidget);
      expect(find.textContaining('•••• 4321'), findsWidgets);
      expect(find.text('Fatura atual (soma dos itens)'), findsOneWidget);
      // Os itens somam a fatura atual (R$ 830,10): sem aviso de diferença.
      expect(find.textContaining('diferença de'), findsNothing);
    });

    testWidgets('créditos e tarifas aparecem, e a diferença para a fatura é '
        'avisada', (tester) async {
      repository.statements['acc-credit'] = fakeStatement([
        fakeItem('mercado', 900),
        fakeItem(
          'pagamento',
          500,
          description: 'Pagamento recebido',
          kind: OpenFinanceCardItemKind.payment,
        ),
        fakeItem(
          'anuidade',
          20,
          description: 'Anuidade',
          kind: OpenFinanceCardItemKind.fee,
        ),
      ]);

      await pumpDetail(tester, _credit);

      expect(find.textContaining('pagamento da fatura'), findsOneWidget);
      expect(
        find.textContaining('quita a fatura anterior e não entra no total'),
        findsOneWidget,
      );
      expect(find.text('Tarifas e encargos'), findsOneWidget);
      expect(find.textContaining('tarifa, não vira despesa'), findsOneWidget);
      expect(find.textContaining('vão para os gastos do mês'), findsOneWidget);
      // 900 + 20 de tarifa ≠ 830,10 da fatura atual.
      expect(find.textContaining('diferença de'), findsOneWidget);
    });

    testWidgets('copia o diagnóstico e a fatura em CSV que a API mandou', (
      tester,
    ) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      repository.statements['acc-credit'] = fakeStatement(
        [fakeItem('mercado', 830.1)],
        fetchedCount: 12,
        leftOutInstallments: 1,
        diagnostics: const {'fetched': 12},
        billCsv: 'date,title,amount\n2026-10-28,Compra,"830,10"',
      );
      await pumpDetail(tester, _credit);

      expect(
        find.textContaining('12 transações buscadas desde'),
        findsOneWidget,
      );
      expect(find.textContaining('1 parcela fora dele'), findsOneWidget);

      await tester.tap(find.text('Copiar transações para diagnóstico'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copiar fatura em CSV'));
      await tester.pumpAndSettle();

      expect(copied, [
        '{\n  "fetched": 12\n}',
        'date,title,amount\n2026-10-28,Compra,"830,10"',
      ]);
    });

    testWidgets('a conta corrente não tem itens da fatura', (tester) async {
      await pumpDetail(tester, _checking);

      expect(find.text('Itens da fatura do mês'), findsNothing);
    });
  });
}
