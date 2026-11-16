import '../../../expenses/domain/entities/external_expense.dart';
import '../entities/open_finance_account.dart';
import '../entities/open_finance_bank.dart';
import '../entities/open_finance_transaction.dart';
import 'open_finance_text.dart';

/// O que um item da fatura do cartão é.
enum OpenFinanceCardItemKind {
  /// Compra: vira despesa no Leme.
  purchase,

  /// Estorno, cashback ou outro crédito: abate da fatura.
  refund,

  /// Pagamento da fatura anterior: quita a fatura que já fechou e não entra
  /// no total desta.
  payment,

  /// Pagamento antecipado: o que os pagamentos do período passam da fatura
  /// anterior abate desta, como no app do banco. Sai da divisão feita por
  /// [OpenFinanceExpenseRules.earlyPayments], não de
  /// [OpenFinanceExpenseRules.cardItemKind].
  earlyPayment,

  /// Tarifa, anuidade, juros, IOF ou multa, e a devolução deles ("IOF de
  /// volta"): está no total da fatura, mas não é gasto e não vira despesa.
  fee,
}

/// Dados para cadastrar no Leme o cartão de uma conta de cartão de crédito.
typedef OpenFinanceCardSpec = ({
  String nome,
  String emissora,
  String bandeira,
  String finalNumero,
  String nomeTitular,
  int diaVencimento,
  int diaFechamento,
  double limite,
  String cor,
  String icone,
});

/// Quais transações do Pluggy viram despesas no Leme, e como.
///
/// - **Cartão de crédito**: a fatura como o banco mostra. Toda compra, no
///   cartão físico ou nos virtuais e adicionais, soma; estorno, cashback e
///   pagamento antecipado entram negativos e abatem. Assim a soma das
///   despesas do mês é a fatura atual. Ficam de fora o pagamento da fatura
///   anterior e tarifas e encargos (anuidade, juros, IOF, multa) com a
///   devolução deles. Não há investimento na fatura: a categoria do Pluggy
///   às vezes marca uma parcela como "Fixed income", mas é compra. Atenção
///   ao `operationType`: no Open
///   Finance, `PAGAMENTO` é a compra (o "pagamento" feito com o cartão); o
///   pagamento da fatura é `PAGAMENTO_FATURA`, ou "Pagamento recebido" na
///   descrição.
/// - **Conta corrente**: toda saída (valor negativo), menos tarifas e
///   encargos, pagamento de fatura, transferência para conta do mesmo
///   CPF/CNPJ e aplicação em investimento, que não são gastos ou
///   duplicariam o que já foi contado.
/// - **Nas duas**: compra internacional entra pelo valor convertido para a
///   moeda da conta. Tarifa (e, na conta, investimento) é reconhecida pelo
///   tipo da operação, pela categoria do Pluggy ou pela descrição.
abstract final class OpenFinanceExpenseRules {
  /// Contas que podem sincronizar gastos.
  static bool canSync(OpenFinanceAccount account) =>
      account.type == OpenFinanceAccountType.creditCard ||
      account.type == OpenFinanceAccountType.checking;

  /// [earlyPayments]: no cartão, quanto de cada pagamento abate a fatura
  /// (ver [earlyPayments]).
  static List<ExternalExpense> expensesFrom({
    required OpenFinanceAccount account,
    required List<OpenFinanceTransaction> transactions,
    Map<String, OpenFinanceCategory> categories = const {},
    Map<String, double> earlyPayments = const {},
  }) {
    if (!account.isCreditCard) {
      return [
        for (final transaction in transactions)
          if (_isAccountExpense(
            transaction,
            categories[transaction.categoryId],
          ))
            _toExpense(
              account,
              transaction,
              categories[transaction.categoryId],
              transaction.accountAmount.abs(),
            ),
      ];
    }
    final purchaseSign = cardPurchaseSign(transactions);
    return [
      for (final transaction in transactions)
        if (cardExpenseValue(
              transaction,
              purchaseSign,
              categories[transaction.categoryId],
              earlyPayments,
            )
            case final value?)
          _toExpense(
            account,
            transaction,
            categories[transaction.categoryId],
            value,
          ),
    ];
  }

  /// Quanto um item da fatura soma nos gastos do mês, ou `null` se fica de
  /// fora: a compra soma; o estorno e o pagamento antecipado abatem, como
  /// na fatura do banco. Tarifas e o pagamento da fatura anterior ficam de
  /// fora. Um crédito sem pista de estorno (pelo tipo ou
  /// pela descrição) abate da fatura, mas não entra: pode ser um pagamento
  /// com descrição que o app não conhece.
  static double? cardExpenseValue(
    OpenFinanceTransaction transaction,
    int purchaseSign,
    OpenFinanceCategory? category,
    Map<String, double> earlyPayments,
  ) {
    if (transaction.amount == 0) return null;
    final kind = cardItemKind(transaction, purchaseSign, category);
    return switch (kind) {
      OpenFinanceCardItemKind.purchase => billAmount(
        transaction,
        kind,
        purchaseSign,
      ),
      OpenFinanceCardItemKind.refund when isCardCredit(transaction) =>
        billAmount(transaction, kind, purchaseSign),
      OpenFinanceCardItemKind.payment =>
        switch (earlyPayments[transaction.id]) {
          final early? => -early,
          null => null,
        },
      _ => null,
    };
  }

  /// Valor do item como na fatura do banco: positivo o que cobra, negativo
  /// o que abate (estorno, tarifa devolvida, pagamento).
  static double billAmount(
    OpenFinanceTransaction transaction,
    OpenFinanceCardItemKind kind,
    int purchaseSign,
  ) {
    final value = transaction.accountAmount.abs();
    return switch (kind) {
      OpenFinanceCardItemKind.purchase => value,
      OpenFinanceCardItemKind.refund ||
      OpenFinanceCardItemKind.payment ||
      OpenFinanceCardItemKind.earlyPayment => -value,
      OpenFinanceCardItemKind.fee =>
        transaction.amount * purchaseSign < 0 ? -value : value,
    };
  }

  /// O maior pagamento de fatura entre [transactions]: sem a fatura anterior
  /// no Pluggy, é o que a quitou (no Nubank de 04/12, os 7.169,71). Nulo
  /// sem pagamento.
  static double? largestPayment(List<OpenFinanceTransaction> transactions) {
    final purchaseSign = cardPurchaseSign(transactions);
    double? largest;
    for (final transaction in transactions) {
      if (transaction.amount * purchaseSign >= 0) continue;
      if (cardItemKind(transaction, purchaseSign) !=
          OpenFinanceCardItemKind.payment) {
        continue;
      }
      final value = transaction.accountAmount.abs();
      if (largest == null || value > largest) largest = value;
    }
    return largest;
  }

  /// Quanto de cada pagamento do período abate desta fatura, por id.
  ///
  /// Os pagamentos quitam primeiro a fatura anterior ([previousBill], o
  /// total dela); o que passa disso é pagamento antecipado desta, e o banco
  /// já o desconta da fatura atual. Ex.: fatura anterior de 7.169,71 e
  /// pagamentos de 7.169,71, 95 e 150 no período: 95 e 150 abatem desta.
  /// No mesmo dia, o maior primeiro: é o que costuma quitar a anterior. Sem
  /// o total da anterior, não dá para saber, e nenhum abate.
  static Map<String, double> earlyPayments(
    List<OpenFinanceTransaction> transactions, {
    required double? previousBill,
  }) {
    if (previousBill == null) return const {};
    final purchaseSign = cardPurchaseSign(transactions);
    final payments =
        [
          for (final transaction in transactions)
            if (transaction.amount * purchaseSign < 0 &&
                cardItemKind(transaction, purchaseSign) ==
                    OpenFinanceCardItemKind.payment)
              transaction,
        ]..sort((a, b) {
          final byDate = a.date.compareTo(b.date);
          return byDate != 0
              ? byDate
              : b.accountAmount.abs().compareTo(a.accountAmount.abs());
        });

    var owed = previousBill.abs();
    final early = <String, double>{};
    for (final payment in payments) {
      final value = payment.accountAmount.abs();
      final settles = value < owed ? value : owed;
      owed -= settles;
      final rest = ((value - settles) * 100).round() / 100;
      if (rest > 0) early[payment.id] = rest;
    }
    return early;
  }

  /// Operações do Open Finance que são tarifas ou encargos do banco.
  static const _feeOperations = {
    'TARIFA',
    'PACOTE_TARIFA_SERVICOS',
    'TARIFA_SERVICOS_AVULSOS',
    'ENCARGOS_JUROS_CHEQUE_ESPECIAL',
  };

  /// Operações do Open Finance de investimento.
  static const _investmentOperations = {
    'RESGATE_APLIC_FINANCEIRA',
    'RENDIMENTO_APLIC_FINANCEIRA',
  };

  /// Descrições de tarifas e encargos, nas duas contas.
  static const _feeTerms = [
    'tarifa',
    'tarifas',
    'anuidade',
    'iof',
    'juros',
    'encargo',
    'encargos',
    'cesta de servicos',
    'pacote de servicos',
  ];

  /// Na fatura, "taxa" e "multa" são do banco; na conta corrente podem ser
  /// gastos de verdade (taxa de condomínio, multa de trânsito).
  static const _cardFeeTerms = ['taxa', 'taxas', 'multa'];

  /// Categorias do Pluggy (em inglês) de tarifas.
  static const _feeCategories = [
    'bank fees',
    'account fees',
    'credit card fees',
  ];

  /// Descrições de aplicações, nos nomes que os bancos usam.
  static const _investmentTerms = [
    'aplicacao',
    'aplicacoes',
    'aplic',
    'investimento',
    'investimentos',
    'investido',
    'invest',
    'nuinvest',
    'rdb',
    'cdb',
    'lci',
    'lca',
    'tesouro direto',
    'caixinha',
    'caixinhas',
    'dinheiro guardado',
    'cofrinho',
    'cofrinhos',
    'porquinho',
    'poupanca',
  ];

  /// Categorias do Pluggy (em inglês) de investimento: a de primeiro nível
  /// e as de baixo, para quando só a da transação é conhecida.
  static const _investmentCategories = [
    'investments',
    'investment',
    'fixed income',
    'variable income',
    'mutual funds',
  ];

  /// Créditos na fatura. `PAGAMENTO` não entra aqui de propósito: nos
  /// cartões do Open Finance ele marca as compras.
  static const _cardNonPurchases = {'PAGAMENTO_FATURA', 'ESTORNO', 'CASHBACK'};

  static const _billPaymentOperations = {'PAGAMENTO_FATURA'};

  static const _billPaymentTerms = [
    'pagamento recebido',
    'pagamento de fatura',
    'pagamento da fatura',
    'pagamento fatura',
  ];

  /// Descrições de estornos e créditos na fatura.
  static const _refundTerms = ['estorno', 'cashback', 'reembolso'];

  /// Pagamento da fatura, pelo tipo ou pela descrição.
  static bool isBillPayment(OpenFinanceTransaction transaction) {
    if (_billPaymentOperations.contains(transaction.operationType)) {
      return true;
    }
    final description = normalizeForMatching(transaction.description);
    return _billPaymentTerms.any((term) => containsWord(description, term));
  }

  /// Classifica um item da fatura; [purchaseSign] vem de [cardPurchaseSign].
  ///
  /// O tipo, a descrição e a [category] mandam; sem pista neles, vale o
  /// sinal: do lado das compras é compra, do outro lado é crédito. Um
  /// crédito com `operationType` `PAGAMENTO` (banco que não usa
  /// `PAGAMENTO_FATURA`) é o pagamento da fatura. A tarifa e a devolução
  /// dela ("IOF de volta", "Estorno de anuidade") são as duas [fee]: ficam
  /// juntas fora das despesas.
  static OpenFinanceCardItemKind cardItemKind(
    OpenFinanceTransaction transaction,
    int purchaseSign, [
    OpenFinanceCategory? category,
  ]) {
    if (_feeOperations.contains(transaction.operationType)) {
      return OpenFinanceCardItemKind.fee;
    }
    if (isBillPayment(transaction)) return OpenFinanceCardItemKind.payment;
    if (isFee(transaction, category, onCard: true)) {
      return OpenFinanceCardItemKind.fee;
    }
    if (isCardCredit(transaction)) return OpenFinanceCardItemKind.refund;
    if (transaction.amount * purchaseSign > 0) {
      return OpenFinanceCardItemKind.purchase;
    }
    return transaction.operationType == 'PAGAMENTO'
        ? OpenFinanceCardItemKind.payment
        : OpenFinanceCardItemKind.refund;
  }

  /// Tarifa ou encargo do banco (anuidade, juros, IOF…), pelo tipo da
  /// operação, pela categoria ou pela descrição. [onCard]: item da fatura,
  /// onde "taxa" e "multa" também são do banco.
  static bool isFee(
    OpenFinanceTransaction transaction,
    OpenFinanceCategory? category, {
    bool onCard = false,
  }) {
    if (_feeOperations.contains(transaction.operationType)) return true;
    final categoryText = _categoryText(transaction, category);
    if (_feeCategories.any((term) => containsWord(categoryText, term))) {
      return true;
    }
    final description = normalizeForMatching(transaction.description);
    return [
      ..._feeTerms,
      if (onCard) ..._cardFeeTerms,
    ].any((term) => containsWord(description, term));
  }

  /// Aplicação, resgate ou outro movimento de investimento, pelo tipo da
  /// operação, pela categoria ou pela descrição.
  static bool isInvestment(
    OpenFinanceTransaction transaction,
    OpenFinanceCategory? category,
  ) {
    if (_investmentOperations.contains(transaction.operationType)) {
      return true;
    }
    final categoryText = _categoryText(transaction, category);
    if (_investmentCategories.any((term) => containsWord(categoryText, term))) {
      return true;
    }
    final description = normalizeForMatching(transaction.description);
    return _investmentTerms.any((term) => containsWord(description, term));
  }

  /// A categoria do Pluggy (a de cima, a da transação e a que veio nela),
  /// pronta para comparar.
  static String _categoryText(
    OpenFinanceTransaction transaction,
    OpenFinanceCategory? category,
  ) => normalizeForMatching(
    [
      category?.rootDescription,
      category?.description,
      transaction.category,
    ].nonNulls.join(' | '),
  );

  /// Final do cartão usado na compra: o do virtual ou adicional, quando o
  /// Pluggy manda; senão, o da conta.
  static String cardDigitsFor(
    OpenFinanceAccount account,
    OpenFinanceTransaction transaction,
  ) {
    final digits = transaction.cardDigits;
    return digits.isNotEmpty ? digits : account.lastDigits;
  }

  /// Pagamento da fatura, estorno ou cashback, pelo tipo ou pela descrição.
  static bool isCardCredit(OpenFinanceTransaction transaction) {
    if (_cardNonPurchases.contains(transaction.operationType)) return true;
    if (isBillPayment(transaction)) return true;
    final description = normalizeForMatching(transaction.description);
    return _refundTerms.any((term) => containsWord(description, term));
  }

  /// Sinal das compras no cartão (1 ou -1). A documentação do Pluggy diz
  /// que compra é positiva, mas o exemplo dela mesma e alguns conectores
  /// mandam ao contrário. Então vale o sinal da maioria das transações que
  /// não são pagamento nem estorno (uma fatura é quase só compras); no
  /// empate, o oposto do pagamento da fatura; sem pista, o da documentação.
  static int cardPurchaseSign(List<OpenFinanceTransaction> transactions) {
    int majority(Iterable<OpenFinanceTransaction> list) {
      final negatives = list.where((t) => t.amount < 0).length;
      final positives = list.where((t) => t.amount > 0).length;
      return negatives == positives ? 0 : (negatives > positives ? -1 : 1);
    }

    final purchases = majority(transactions.where((t) => !isCardCredit(t)));
    if (purchases != 0) return purchases;
    final credits = majority(transactions.where(isCardCredit));
    return credits == 0 ? 1 : -credits;
  }

  /// Total dos itens do cartão como na fatura atual do banco: compras e
  /// tarifas, menos estornos e [earlyPayments]; o pagamento da fatura
  /// anterior fica de fora. É o número que tem que bater com o total que o
  /// banco informa — mesmo não virando despesa, as tarifas estão na fatura.
  static double cardItemsTotal(
    List<OpenFinanceTransaction> transactions, {
    Map<String, double> earlyPayments = const {},
  }) {
    final purchaseSign = cardPurchaseSign(transactions);
    var total = 0.0;
    for (final transaction in transactions) {
      if (transaction.amount == 0) continue;
      final kind = cardItemKind(transaction, purchaseSign);
      total += kind == OpenFinanceCardItemKind.payment
          ? -(earlyPayments[transaction.id] ?? 0)
          : billAmount(transaction, kind, purchaseSign);
    }
    return total;
  }

  /// Descrições de saídas da conta que não são gastos.
  static const _accountNonExpenseTerms = [
    'fatura',
    'transferencia entre contas',
  ];

  /// Categorias do Pluggy (em inglês) que não são gastos na conta corrente.
  static const _accountNonExpenseCategories = [
    'same person transfer',
    'credit card',
  ];

  static bool _isAccountExpense(
    OpenFinanceTransaction transaction,
    OpenFinanceCategory? category,
  ) {
    if (transaction.amount >= 0) return false;
    if (transaction.operationType == 'PAGAMENTO_FATURA') return false;
    if (transaction.isSamePersonTransfer) return false;
    if (isFee(transaction, category)) return false;
    if (isInvestment(transaction, category)) return false;

    final categoryText = _categoryText(transaction, category);
    if (_accountNonExpenseCategories.any(categoryText.contains)) return false;

    final description = normalizeForMatching(transaction.description);
    return !_accountNonExpenseTerms.any(
      (term) => containsWord(description, term),
    );
  }

  static ExternalExpense _toExpense(
    OpenFinanceAccount account,
    OpenFinanceTransaction transaction,
    OpenFinanceCategory? category,
    double value,
  ) {
    return ExternalExpense(
      externalId: transaction.id,
      description: itemDescription(transaction, category),
      value: value,
      category: _cardSafeCategory(
        account,
        lemeCategory(
          root: category?.rootDescription ?? transaction.category,
          leaf: category?.description ?? transaction.category,
        ),
      ),
      paymentMethod: account.isCreditCard
          ? 'CREDIT_CARD'
          : paymentMethodOf(transaction),
      date: transaction.date,
      // A API exige parcelas no crédito; cada parcela do Pluggy já vem como
      // uma transação do mês.
      installments: account.isCreditCard ? 1 : null,
      externalCategoryId: transaction.categoryId,
      externalCategory: category?.label ?? transaction.category,
    );
  }

  /// Compra no cartão não é aplicação: o Pluggy às vezes põe uma parcela
  /// em "Fixed income" (investimento), e ela iria para os investimentos do
  /// Leme.
  static String _cardSafeCategory(OpenFinanceAccount account, String category) =>
      account.isCreditCard && category == 'INVESTMENTS' ? 'OTHERS' : category;

  static final _installmentInDescription = RegExp(r'\d{1,3}/\d{1,3}\s*$');

  /// Descrição do item com a parcela, ex.: "MAGALU (2/10)". Se o banco já
  /// escreve a parcela na descrição ("Shopee *Loja 4/5"), fica como está.
  static String itemDescription(
    OpenFinanceTransaction transaction, [
    OpenFinanceCategory? category,
  ]) {
    final description = transaction.description.isEmpty
        ? (category?.label ?? 'Gasto no Open Finance')
        : transaction.description;
    final installment =
        (transaction.totalInstallments ?? 0) > 1 &&
            transaction.installmentNumber != null &&
            !_installmentInDescription.hasMatch(description)
        ? ' (${transaction.installmentNumber}/${transaction.totalInstallments})'
        : '';
    return '$description$installment';
  }

  /// Categoria do Leme para a categoria do Pluggy (nomes em inglês): a de
  /// primeiro nível manda, e algumas subcategorias puxam para uma mais exata.
  static String lemeCategory({String? root, String? leaf}) {
    final normalizedLeaf = normalizeForMatching(leaf ?? '');
    for (final (terms, category) in _leafCategories) {
      if (terms.any((term) => containsWord(normalizedLeaf, term))) {
        return category;
      }
    }
    final normalizedRoot = normalizeForMatching(root ?? leaf ?? '');
    return _rootCategories[normalizedRoot] ?? 'OTHERS';
  }

  static const _rootCategories = {
    'income': 'OTHERS',
    'loans and financing': 'OTHERS',
    'investments': 'INVESTMENTS',
    'same person transfer': 'OTHERS',
    'transfers': 'OTHERS',
    'legal obligations': 'TAXES',
    'services': 'SERVICES',
    'shopping': 'OTHERS',
    'digital services': 'SERVICES',
    'groceries': 'FOOD',
    'food and drinks': 'FOOD',
    'travel': 'LEISURE',
    'donations': 'OTHERS',
    'gambling': 'LEISURE',
    'taxes': 'TAXES',
    'bank fees': 'SERVICES',
    'housing': 'HOUSING',
    'healthcare': 'HEALTH',
    'transportation': 'TRANSPORT',
    'insurance': 'SERVICES',
    'leisure': 'LEISURE',
    'education': 'EDUCATION',
  };

  static const _leafCategories = <(List<String>, String)>[
    (['clothing', 'clothes', 'shoes'], 'CLOTHING'),
    (['education', 'school', 'university', 'courses', 'course'], 'EDUCATION'),
    (['pharmacy', 'drugstore', 'health'], 'HEALTH'),
    (['gas stations', 'fuel', 'parking', 'tolls'], 'TRANSPORT'),
    (['restaurants', 'food delivery', 'groceries', 'supermarket'], 'FOOD'),
  ];

  /// Forma de pagamento do Leme para uma saída da conta corrente.
  static String paymentMethodOf(OpenFinanceTransaction transaction) {
    final operation = transaction.operationType ?? '';
    final method = transaction.paymentMethod ?? '';
    if (operation == 'PIX' || method == 'PIX') return 'PIX';
    if (operation == 'BOLETO' || method == 'BOLETO') return 'BOLETO';
    if (operation == 'CARTAO') return 'DEBIT_CARD';
    if (operation.startsWith('TRANSFERENCIA') ||
        const {'TED', 'DOC'}.contains(operation) ||
        const {'TED', 'DOC'}.contains(method)) {
      return 'TRANSFER';
    }
    return 'OTHERS';
  }

  /// Mesmo cartão: os últimos 4 dígitos batem.
  static bool sameCardNumber(String lemeFinal, String pluggyLastDigits) {
    String last4(String value) {
      final digits = value.replaceAll(RegExp(r'\D'), '');
      return digits.length > 4 ? digits.substring(digits.length - 4) : digits;
    }

    final pluggy = last4(pluggyLastDigits);
    return pluggy.isNotEmpty && last4(lemeFinal) == pluggy;
  }

  /// Final que identifica o cartão no Leme ("0000" quando o Pluggy não
  /// manda o número).
  static String lemeFinal(String digits) => digits.isEmpty ? '0000' : digits;

  /// O cartão como o Leme guarda, a partir do que o Pluggy sabe dele.
  ///
  /// [digits] diferente do final da conta é um cartão virtual (ou adicional)
  /// da mesma fatura: ganha "virtual" no nome e limite zero, porque divide o
  /// limite com o cartão da conta e não pode somar de novo no total.
  static OpenFinanceCardSpec cardFor(
    OpenFinanceBank bank,
    OpenFinanceAccount account, {
    String? digits,
  }) {
    final credit = account.creditData;
    final due = credit?.balanceDueDate?.day ?? 10;
    final close = credit?.balanceCloseDate?.day ?? ((due - 8) % 28) + 1;
    final owner = account.owner?.trim() ?? '';
    final finalNumber = digits ?? account.lastDigits;
    final isVirtual = finalNumber != account.lastDigits;
    final name = account.productName.isEmpty ? bank.name : account.productName;

    return (
      nome: isVirtual ? '$name virtual' : name,
      emissora: issuerOf(bank.name),
      bandeira: brandOf(credit?.brand),
      finalNumero: lemeFinal(finalNumber),
      nomeTitular: owner.isEmpty ? 'Titular do cartão' : owner,
      diaVencimento: due,
      diaFechamento: close,
      limite: isVirtual
          ? 0
          : credit?.creditLimit ?? credit?.availableCreditLimit ?? 0,
      cor: cardColorFor(bank.primaryColor),
      icone: 'credit_card',
    );
  }

  static const _issuers = <(String, String)>[
    ('nubank', 'NUBANK'),
    ('itau', 'ITAU'),
    ('bradesco', 'BRADESCO'),
    ('banco do brasil', 'BANCO_DO_BRASIL'),
    ('santander', 'SANTANDER'),
    ('caixa', 'CAIXA'),
    ('inter', 'INTER'),
    ('c6', 'C6_BANK'),
    ('mercado pago', 'MERCADO_PAGO'),
    ('picpay', 'PICPAY'),
    ('pagseguro', 'PAGSEGURO'),
    ('pagbank', 'PAGSEGURO'),
    ('original', 'ORIGINAL'),
    ('btg', 'BTG_PACTUAL'),
    ('will', 'WILL_BANK'),
    ('neon', 'NEON'),
    ('agibank', 'AGIBANK'),
  ];

  /// Emissora do Leme (`NUBANK`, `ITAU`…) pelo nome do banco.
  static String issuerOf(String bankName) {
    final name = normalizeForMatching(bankName);
    for (final (term, issuer) in _issuers) {
      if (containsWord(name, term)) return issuer;
    }
    return 'OUTRO';
  }

  static const _brands = {
    'VISA',
    'MASTERCARD',
    'ELO',
    'AMEX',
    'HIPERCARD',
    'DINERS',
    'DISCOVER',
    'JCB',
    'AURA',
    'CABAL',
    'MAESTRO',
  };

  /// Bandeira do Leme pela que o Pluggy manda.
  static String brandOf(String? pluggyBrand) {
    final brand = (pluggyBrand ?? '').toUpperCase().replaceAll(' ', '');
    if (brand.startsWith('MASTER')) return 'MASTERCARD';
    if (brand.contains('AMERICAN') || brand == 'AMEX') return 'AMEX';
    if (brand.startsWith('DINERS')) return 'DINERS';
    return _brands.contains(brand) ? brand : 'OUTRA';
  }

  /// As cores que o Leme oferece para cartão (as mesmas do cadastro manual,
  /// em `card_options.dart`), como a API guarda.
  static const cardColors = [
    '#4CAF50',
    '#2196F3',
    '#F44336',
    '#FF9800',
    '#9C27B0',
    '#00BCD4',
    '#FF5722',
    '#607D8B',
    '#795548',
    '#E91E63',
  ];

  /// A cor do Leme mais perto da cor da marca do banco.
  static String cardColorFor(String? brandHex) {
    final brand = _rgb(brandHex);
    if (brand == null) return '#607D8B';
    var best = cardColors.first;
    var bestDistance = double.infinity;
    for (final candidate in cardColors) {
      final (r, g, b) = _rgb(candidate)!;
      final distance =
          ((r - brand.$1) * (r - brand.$1) +
                  (g - brand.$2) * (g - brand.$2) +
                  (b - brand.$3) * (b - brand.$3))
              .toDouble();
      if (distance < bestDistance) {
        bestDistance = distance;
        best = candidate;
      }
    }
    return best;
  }

  static (int, int, int)? _rgb(String? hex) {
    final clean = (hex ?? '').replaceFirst('#', '');
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(clean)) return null;
    final value = int.parse(clean, radix: 16);
    return ((value >> 16) & 0xff, (value >> 8) & 0xff, value & 0xff);
  }
}
