import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_account.dart';
import 'package:finance_app_mobile/features/open_finance/domain/entities/open_finance_transaction.dart';
import 'package:finance_app_mobile/features/open_finance/domain/services/open_finance_expense_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

final _card = fakeAccount(
  id: 'card',
  name: 'ultraviolet-black',
  type: OpenFinanceAccountType.creditCard,
  number: '8841',
  owner: 'LUCAS TESTE',
  creditData: OpenFinanceCreditData(
    brand: 'MASTERCARD',
    creditLimit: 20000,
    availableCreditLimit: 10187.44,
    balanceCloseDate: DateTime(2026, 11, 3),
    balanceDueDate: DateTime(2026, 11, 10),
  ),
);

final _checking = fakeAccount(
  id: 'checking',
  name: 'Nu Pagamentos S.A. - Instituição de Pagamento',
);

OpenFinanceTransaction _tx(
  String id,
  double amount, {
  String description = 'Compra',
  String? categoryId,
  String? category,
  String? operationType,
  String? paymentMethod,
  String? payer,
  String? receiver,
  int? installment,
  int? installments,
}) => OpenFinanceTransaction(
  id: id,
  accountId: 'acc',
  description: description,
  amount: amount,
  date: DateTime(2026, 11, 10),
  categoryId: categoryId,
  category: category,
  operationType: operationType,
  paymentMethod: paymentMethod,
  payerDocument: payer,
  receiverDocument: receiver,
  installmentNumber: installment,
  totalInstallments: installments,
);

const _restaurants = OpenFinanceCategory(
  id: '11010000',
  description: 'Restaurants',
  descriptionTranslated: 'Restaurantes',
  parentId: '11000000',
  parentDescription: 'Food and drinks',
);

const _cardFees = OpenFinanceCategory(
  id: '16030000',
  description: 'Credit card fees',
  parentId: '16000000',
  parentDescription: 'Bank fees',
);

const _automaticInvestment = OpenFinanceCategory(
  id: '03010000',
  description: 'Automatic investment',
  parentId: '03000000',
  parentDescription: 'Investments',
);

void main() {
  group('cartão de crédito', () {
    test('compras viram despesas, estorno e cashback abatem; o pagamento da '
        'fatura anterior fica de fora', () {
      final expenses = OpenFinanceExpenseRules.expensesFrom(
        account: _card,
        transactions: [
          _tx('compra', 42.9, description: 'IFOOD'),
          _tx('pagamento', -9812.56, description: 'Pagamento recebido'),
          _tx('estorno', -30, operationType: 'ESTORNO'),
          _tx('cashback', -5, operationType: 'CASHBACK'),
          // Crédito sem pista: abate da fatura, mas não entra.
          _tx('credito', -12),
        ],
      );

      expect(
        {for (final e in expenses) e.externalId: e.value},
        {'compra': 42.9, 'estorno': -30, 'cashback': -5},
      );
      final purchase = expenses.first;
      expect(purchase.value, 42.9);
      expect(purchase.paymentMethod, 'CREDIT_CARD');
      expect(purchase.installments, 1);
      expect(purchase.date, DateTime(2026, 11, 10));
    });

    test('Open Finance: compra vem com operationType PAGAMENTO e entra; só '
        'PAGAMENTO_FATURA é pagamento da fatura', () {
      final expenses = OpenFinanceExpenseRules.expensesFrom(
        account: _card,
        transactions: [
          _tx(
            'cantina',
            18.89,
            description: 'CANTINA',
            operationType: 'PAGAMENTO',
          ),
          _tx('ifood', 42.9, description: 'IFOOD', operationType: 'PAGAMENTO'),
          _tx(
            'uber',
            15,
            description: 'UBER *TRIP',
            operationType: 'PAGAMENTO',
          ),
          _tx(
            'fatura',
            -9812.56,
            description: 'Pagamento recebido',
            operationType: 'PAGAMENTO_FATURA',
          ),
          _tx('estorno', -30, description: 'Loja X', operationType: 'ESTORNO'),
        ],
      );

      expect(
        [
          for (final e in expenses)
            if (e.value > 0) e.externalId,
        ],
        ['cantina', 'ifood', 'uber'],
      );
      expect(expenses.map((e) => e.externalId), isNot(contains('fatura')));
    });

    test('crédito com operationType PAGAMENTO é o pagamento da fatura', () {
      final purchases = [
        _tx('a', 10, operationType: 'PAGAMENTO'),
        _tx('b', 20, operationType: 'PAGAMENTO'),
      ];
      final payment = _tx(
        'p',
        -500,
        description: 'PAGAMENTO FATURA CARTAO',
        operationType: 'PAGAMENTO',
      );
      final sign = OpenFinanceExpenseRules.cardPurchaseSign([
        ...purchases,
        payment,
      ]);

      expect(sign, 1);
      expect(
        OpenFinanceExpenseRules.cardItemKind(payment, sign),
        OpenFinanceCardItemKind.payment,
      );
      expect(
        OpenFinanceExpenseRules.cardItemKind(purchases.first, sign),
        OpenFinanceCardItemKind.purchase,
      );
      expect(
        OpenFinanceExpenseRules.expensesFrom(
          account: _card,
          transactions: [...purchases, payment],
        ).map((e) => e.externalId),
        ['a', 'b'],
      );
    });

    test('conector que manda compra negativa: as compras entram mesmo '
        'assim', () {
      final expenses = OpenFinanceExpenseRules.expensesFrom(
        account: _card,
        transactions: [
          _tx('ifood', -42.9, description: 'IFOOD'),
          _tx('uber', -15, description: 'UBER *TRIP'),
          _tx('pagamento', 9812.56, description: 'Pagamento recebido'),
        ],
      );

      expect(expenses.map((e) => e.externalId), ['ifood', 'uber']);
      expect(expenses.map((e) => e.value), [42.9, 15]);
    });

    test('sinal da compra: maioria das compras, depois o oposto do '
        'pagamento, depois o da documentação', () {
      int sign(List<OpenFinanceTransaction> list) =>
          OpenFinanceExpenseRules.cardPurchaseSign(list);

      expect(sign([_tx('a', -10), _tx('b', -20), _tx('c', 5)]), -1);
      expect(sign([_tx('a', 10), _tx('b', 20), _tx('c', -5)]), 1);
      expect(
        sign([
          _tx('a', 10),
          _tx('b', -10),
          _tx('p', 100, description: 'Pagamento recebido'),
        ]),
        -1,
      );
      expect(sign([_tx('a', 10), _tx('b', -10)]), 1);
      expect(sign(const []), 1);
    });

    test('pagamento e estorno são reconhecidos pela descrição', () {
      expect(
        OpenFinanceExpenseRules.isCardCredit(
          _tx('p', -100, description: 'Pagamento recebido'),
        ),
        isTrue,
      );
      expect(
        OpenFinanceExpenseRules.isCardCredit(
          _tx('e', -30, description: 'Estorno - Loja X'),
        ),
        isTrue,
      );
      expect(
        OpenFinanceExpenseRules.isCardCredit(
          _tx('c', 30, description: 'IFOOD'),
        ),
        isFalse,
      );
    });

    test('tarifas e encargos não viram despesa', () {
      final expenses = OpenFinanceExpenseRules.expensesFrom(
        account: _card,
        transactions: [
          _tx('compra', 42.9, description: 'IFOOD'),
          _tx('tarifa', 9.9, description: 'Tarifa', operationType: 'TARIFA'),
          _tx('anuidade', 35, description: 'Anuidade 3/12'),
          _tx('iof', 4.08, description: 'IOF de compra internacional'),
          _tx('juros', 12.4, description: 'Juros de rotativo'),
          _tx('multa', 7.2, description: 'Multa por atraso'),
          _tx('saque', 15, description: 'Taxa de saque'),
          _tx('categoria', 3, categoryId: '16030000'),
        ],
        categories: {'16030000': _cardFees},
      );

      expect(expenses.map((e) => e.externalId), ['compra']);
    });

    test('no cartão não há investimento: a parcela que o Pluggy põe em '
        '"Fixed income" é compra, e não vai para Investimentos', () {
      final expenses = OpenFinanceExpenseRules.expensesFrom(
        account: _card,
        transactions: [
          _tx('compra', 42.9, description: 'IFOOD'),
          // Nubank, fatura de 04/12: "RCA*1058358P1 9/10" em Fixed income.
          _tx(
            'rca',
            1186.29,
            description: 'RCA*1058358P1 9/10',
            categoryId: '03010000',
          ),
        ],
        categories: {'03010000': _automaticInvestment},
      );

      expect(expenses.map((e) => e.externalId), ['compra', 'rca']);
      expect(expenses.last.category, 'OTHERS');
      expect(expenses.last.externalCategory, 'Automatic investment');
    });

    test('o total dos itens é como o da fatura: compras e tarifas, menos '
        'estornos, sem o pagamento', () {
      final total = OpenFinanceExpenseRules.cardItemsTotal([
        _tx('compra', 42.9, description: 'IFOOD'),
        _tx('tarifa', 9.9, description: 'Anuidade', operationType: 'TARIFA'),
        _tx('troco', 0.6, description: 'Arredondamento investido'),
        _tx('estorno', -10, description: 'Estorno - Loja'),
        _tx(
          'pagamento',
          -500,
          description: 'Pagamento recebido',
          operationType: 'PAGAMENTO_FATURA',
        ),
      ]);

      expect(total, closeTo(42.9 + 9.9 + 0.6 - 10, 0.001));
    });

    test('tarifa devolvida fica com a tarifa: fora das despesas, as duas', () {
      final expenses = OpenFinanceExpenseRules.expensesFrom(
        account: _card,
        transactions: [
          _tx('compra', 117.38, description: 'Cloudflare'),
          _tx('iof', 4.10, description: 'IOF de compra internacional'),
          _tx('volta', -4.10, description: 'IOF de volta de Cloudflare'),
          _tx('anuidade', 35, description: 'Anuidade'),
          _tx('estorno', -35, description: 'Estorno de anuidade'),
        ],
      );

      expect(expenses.map((e) => e.externalId), ['compra']);
      expect(
        OpenFinanceExpenseRules.cardItemKind(
          _tx('e', -35, description: 'Estorno de anuidade'),
          1,
        ),
        OpenFinanceCardItemKind.fee,
      );
    });

    test('compra internacional entra pelo valor em reais', () {
      final [expense] = OpenFinanceExpenseRules.expensesFrom(
        account: _card,
        transactions: [
          OpenFinanceTransaction(
            id: 'usd',
            accountId: 'acc',
            description: 'OPENAI *CHATGPT',
            amount: 20.2,
            currencyCode: 'USD',
            amountInAccountCurrency: 117.38,
            date: DateTime(2026, 11, 10),
          ),
        ],
      );

      expect(expense.value, 117.38);
    });

    test('parcela leva o número na descrição', () {
      final [expense] = OpenFinanceExpenseRules.expensesFrom(
        account: _card,
        transactions: [
          _tx(
            'p',
            150,
            description: 'MAGALU',
            installment: 2,
            installments: 10,
          ),
        ],
      );

      expect(expense.description, 'MAGALU (2/10)');
      expect(expense.value, 150);
    });

    test('parcela já escrita na descrição não repete', () {
      final [expense] = OpenFinanceExpenseRules.expensesFrom(
        account: _card,
        transactions: [
          _tx(
            'p',
            5.59,
            description: 'Shopee *Bahwolfcomimpe 4/5',
            installment: 4,
            installments: 5,
          ),
        ],
      );

      expect(expense.description, 'Shopee *Bahwolfcomimpe 4/5');
    });

    test('a categoria do Pluggy vai junto, em português, e escolhe a do '
        'Leme', () {
      final [expense] = OpenFinanceExpenseRules.expensesFrom(
        account: _card,
        transactions: [_tx('c', 80, categoryId: '11010000')],
        categories: {'11010000': _restaurants},
      );

      expect(expense.category, 'FOOD');
      expect(expense.externalCategoryId, '11010000');
      expect(expense.externalCategory, 'Restaurantes');
    });
  });

  group('conta corrente', () {
    test('saídas viram despesas; entradas não', () {
      final expenses = OpenFinanceExpenseRules.expensesFrom(
        account: _checking,
        transactions: [
          _tx(
            'pix',
            -35,
            description: 'Pix para Padaria',
            operationType: 'PIX',
          ),
          _tx('salario', 5000, description: 'Salário'),
        ],
      );

      expect(expenses.single.externalId, 'pix');
      expect(expenses.single.value, 35);
      expect(expenses.single.paymentMethod, 'PIX');
      expect(expenses.single.installments, isNull);
      expect(expenses.single.cardId, isNull);
    });

    test('pagamento de fatura, transferência para si e investimento ficam '
        'de fora', () {
      final expenses = OpenFinanceExpenseRules.expensesFrom(
        account: _checking,
        transactions: [
          _tx('fatura', -9812.56, description: 'Pagamento de fatura'),
          _tx('fatura-op', -100, operationType: 'PAGAMENTO_FATURA'),
          _tx('si', -500, payer: '123.456.789-00', receiver: '12345678900'),
          _tx('caixinha', -200, category: 'Investments'),
          _tx('cartao', -300, category: 'Credit card payment'),
          _tx('mesma', -50, category: 'Same person transfer'),
          _tx('aplicacao', -80, description: 'Aplicação RDB'),
          _tx(
            'mercado',
            -120,
            description: 'Supermercado',
            operationType: 'CARTAO',
          ),
        ],
      );

      expect(expenses.map((e) => e.externalId), ['mercado']);
      expect(expenses.single.paymentMethod, 'DEBIT_CARD');
    });

    test('tarifas e encargos não viram despesa', () {
      final expenses = OpenFinanceExpenseRules.expensesFrom(
        account: _checking,
        transactions: [
          _tx('pix', -35, operationType: 'PIX'),
          _tx(
            'tarifa',
            -12.5,
            description: 'Tarifa TED',
            operationType: 'TARIFA',
          ),
          _tx('pacote', -29.9, operationType: 'PACOTE_TARIFA_SERVICOS'),
          _tx('avulsa', -2, operationType: 'TARIFA_SERVICOS_AVULSOS'),
          _tx('cheque', -18, operationType: 'ENCARGOS_JUROS_CHEQUE_ESPECIAL'),
          _tx('iof', -1.2, description: 'IOF sobre saldo devedor'),
          _tx('cesta', -19.9, description: 'Cesta de serviços'),
          _tx('categoria', -5, categoryId: '16030000'),
        ],
        categories: {'16030000': _cardFees},
      );

      expect(expenses.map((e) => e.externalId), ['pix']);
    });

    test('taxa e multa na conta corrente podem ser gastos de verdade', () {
      final expenses = OpenFinanceExpenseRules.expensesFrom(
        account: _checking,
        transactions: [
          _tx('condominio', -650, description: 'Pix Taxa de condomínio'),
          _tx('detran', -195.23, description: 'Boleto DETRAN multa'),
        ],
      );

      expect(expenses.map((e) => e.externalId), ['condominio', 'detran']);
    });

    test('aplicações em investimento não viram despesa', () {
      final expenses = OpenFinanceExpenseRules.expensesFrom(
        account: _checking,
        transactions: [
          _tx('mercado', -120, description: 'Supermercado'),
          _tx('rdb', -300, description: 'Aplicação RDB'),
          _tx('auto', -150, description: 'APLIC AUTOMATICA'),
          _tx('guardado', -200, description: 'Dinheiro guardado'),
          _tx('caixinha', -100, description: 'Guardado na Caixinha'),
          _tx('tesouro', -500, description: 'Compra Tesouro Direto'),
          _tx('poupanca', -80, description: 'Transferência para poupança'),
          _tx('folha', -90, category: 'Fixed income'),
          _tx('categoria', -60, categoryId: '03010000'),
        ],
        categories: {'03010000': _automaticInvestment},
      );

      expect(expenses.map((e) => e.externalId), ['mercado']);
    });

    test('saída em outra moeda entra pelo valor em reais', () {
      final [expense] = OpenFinanceExpenseRules.expensesFrom(
        account: _checking,
        transactions: [
          OpenFinanceTransaction(
            id: 'usd',
            accountId: 'acc',
            description: 'Compra internacional',
            amount: -20.2,
            currencyCode: 'USD',
            amountInAccountCurrency: 117.38,
            date: DateTime(2026, 11, 10),
          ),
        ],
      );

      expect(expense.value, 117.38);
    });

    test('forma de pagamento sai do tipo da operação', () {
      String method(String? operation, [String? payment]) =>
          OpenFinanceExpenseRules.paymentMethodOf(
            _tx('x', -1, operationType: operation, paymentMethod: payment),
          );

      expect(method('PIX'), 'PIX');
      expect(method('BOLETO'), 'BOLETO');
      expect(method('CARTAO'), 'DEBIT_CARD');
      expect(method('TED'), 'TRANSFER');
      expect(method('TRANSFERENCIA_MESMA_INSTITUICAO'), 'TRANSFER');
      expect(method(null, 'PIX'), 'PIX');
      expect(method('OUTROS'), 'OTHERS');
    });
  });

  group('categoria do Leme', () {
    String category({String? root, String? leaf}) =>
        OpenFinanceExpenseRules.lemeCategory(root: root, leaf: leaf);

    test('pela categoria de primeiro nível do Pluggy', () {
      expect(
        category(root: 'Transportation', leaf: 'Taxi and ride-hailing'),
        'TRANSPORT',
      );
      expect(category(root: 'Healthcare', leaf: 'Dentist'), 'HEALTH');
      expect(category(root: 'Housing', leaf: 'Rent'), 'HOUSING');
      expect(category(root: 'Leisure', leaf: 'Cinema'), 'LEISURE');
      expect(category(root: 'Taxes', leaf: 'Income tax'), 'TAXES');
    });

    test('algumas subcategorias puxam para uma mais exata', () {
      expect(category(root: 'Shopping', leaf: 'Clothing'), 'CLOTHING');
      expect(category(root: 'Shopping', leaf: 'Pharmacy'), 'HEALTH');
      expect(category(root: 'Services', leaf: 'Education'), 'EDUCATION');
    });

    test('sem categoria, ou desconhecida, vira Outros', () {
      expect(category(), 'OTHERS');
      expect(category(root: 'Algo novo'), 'OTHERS');
    });
  });

  group('cartão do Leme', () {
    test('mesmo final: compara só os últimos 4 dígitos', () {
      expect(OpenFinanceExpenseRules.sameCardNumber('8841', '8841'), isTrue);
      expect(
        OpenFinanceExpenseRules.sameCardNumber('**** 8841', '8841'),
        isTrue,
      );
      expect(OpenFinanceExpenseRules.sameCardNumber('1234', '8841'), isFalse);
      expect(OpenFinanceExpenseRules.sameCardNumber('', ''), isFalse);
    });

    test('cadastro a partir do Pluggy', () {
      final bank = fakeBank(
        itemId: 'item',
        name: 'Nubank',
        primaryColor: '820ad1',
        accounts: [_card],
      );

      final card = OpenFinanceExpenseRules.cardFor(bank, _card);

      expect(card.nome, 'Ultraviolet Black');
      expect(card.emissora, 'NUBANK');
      expect(card.bandeira, 'MASTERCARD');
      expect(card.finalNumero, '8841');
      expect(card.nomeTitular, 'LUCAS TESTE');
      expect(card.diaVencimento, 10);
      expect(card.diaFechamento, 3);
      expect(card.limite, 20000);
      expect(card.cor, '#9C27B0');
      expect(card.icone, 'credit_card');
    });

    test('emissora e bandeira desconhecidas viram Outro e Outra', () {
      expect(OpenFinanceExpenseRules.issuerOf('Banco Exemplo'), 'OUTRO');
      expect(OpenFinanceExpenseRules.issuerOf('Itaú Personnalité'), 'ITAU');
      expect(OpenFinanceExpenseRules.brandOf('American Express'), 'AMEX');
      expect(OpenFinanceExpenseRules.brandOf('Master'), 'MASTERCARD');
      expect(OpenFinanceExpenseRules.brandOf(null), 'OUTRA');
    });
  });

  group('itens da fatura e cartões virtuais', () {
    test('classifica compra, crédito e tarifa', () {
      OpenFinanceCardItemKind kind(OpenFinanceTransaction t) =>
          OpenFinanceExpenseRules.cardItemKind(t, 1);

      expect(
        kind(_tx('i', 4.08, description: 'IOF compra exterior')),
        OpenFinanceCardItemKind.fee,
      );
      expect(
        kind(_tx('r', 0.6, description: 'Arredondamento investido')),
        OpenFinanceCardItemKind.purchase,
      );

      expect(kind(_tx('c', 42.9)), OpenFinanceCardItemKind.purchase);
      expect(
        kind(_tx('p', -100, description: 'Pagamento recebido')),
        OpenFinanceCardItemKind.payment,
      );
      expect(
        kind(_tx('e', -30, description: 'Estorno Loja')),
        OpenFinanceCardItemKind.refund,
      );
      expect(kind(_tx('a', -5)), OpenFinanceCardItemKind.refund);
      expect(
        kind(_tx('t', 9.9, operationType: 'TARIFA')),
        OpenFinanceCardItemKind.fee,
      );
    });

    test('o final vem do cartão usado na compra, ou o da conta', () {
      final virtual = OpenFinanceTransaction(
        id: 'v',
        accountId: 'acc',
        description: 'UBER',
        amount: 20,
        date: DateTime(2026, 11, 10),
        cardNumber: '**** **** **** 5555',
      );

      expect(OpenFinanceExpenseRules.cardDigitsFor(_card, virtual), '5555');
      expect(
        OpenFinanceExpenseRules.cardDigitsFor(_card, _tx('f', 10)),
        '8841',
      );
    });

    test('cartão virtual: "virtual" no nome e limite zero', () {
      final bank = fakeBank(
        itemId: 'item',
        name: 'Nubank',
        primaryColor: '820ad1',
        accounts: [_card],
      );

      final card = OpenFinanceExpenseRules.cardFor(bank, _card, digits: '5555');

      expect(card.nome, 'Ultraviolet Black virtual');
      expect(card.finalNumero, '5555');
      expect(card.limite, 0);
      expect(card.emissora, 'NUBANK');
      expect(OpenFinanceExpenseRules.cardFor(bank, _card).limite, 20000);
    });
  });
}
