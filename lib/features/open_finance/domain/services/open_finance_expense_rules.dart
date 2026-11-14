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

  /// Pagamento da fatura (normalmente a anterior): não faz parte da fatura.
  payment,

  /// Tarifa (`TARIFA`): está na fatura, mas não vira despesa.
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
/// - **Cartão de crédito**: toda compra, no cartão físico ou nos virtuais e
///   adicionais da mesma fatura. Pagamento da fatura, estorno e cashback
///   ficam de fora. Atenção ao `operationType`: no Open Finance, `PAGAMENTO`
///   é a compra (o "pagamento" feito com o cartão); o pagamento da fatura é
///   `PAGAMENTO_FATURA`, ou "Pagamento recebido" na descrição.
/// - **Conta corrente**: toda saída (valor negativo), menos pagamento de
///   fatura, transferência para conta do mesmo CPF/CNPJ e aplicação em
///   investimento, que não são gastos e duplicariam o que já foi contado.
/// - **Nas duas**: tarifas (`operationType` `TARIFA`) ficam de fora, e
///   compra internacional entra pelo valor convertido para a moeda da conta.
abstract final class OpenFinanceExpenseRules {
  /// Contas que podem sincronizar gastos.
  static bool canSync(OpenFinanceAccount account) =>
      account.type == OpenFinanceAccountType.creditCard ||
      account.type == OpenFinanceAccountType.checking;

  static List<ExternalExpense> expensesFrom({
    required OpenFinanceAccount account,
    required List<OpenFinanceTransaction> transactions,
    Map<String, OpenFinanceCategory> categories = const {},
  }) {
    final purchaseSign = account.isCreditCard
        ? cardPurchaseSign(transactions)
        : -1;
    return [
      for (final transaction in transactions)
        if (_isExpense(
          account,
          transaction,
          categories[transaction.categoryId],
          purchaseSign,
        ))
          _toExpense(account, transaction, categories[transaction.categoryId]),
    ];
  }

  /// Operações que nunca viram despesa.
  static const _ignoredOperations = {'TARIFA'};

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
  /// O tipo e a descrição mandam; sem pista neles, vale o sinal: do lado das
  /// compras é compra, do outro lado é crédito. Um crédito com
  /// `operationType` `PAGAMENTO` (banco que não usa `PAGAMENTO_FATURA`) é o
  /// pagamento da fatura.
  static OpenFinanceCardItemKind cardItemKind(
    OpenFinanceTransaction transaction,
    int purchaseSign,
  ) {
    if (_ignoredOperations.contains(transaction.operationType)) {
      return OpenFinanceCardItemKind.fee;
    }
    if (isBillPayment(transaction)) return OpenFinanceCardItemKind.payment;
    if (isCardCredit(transaction)) return OpenFinanceCardItemKind.refund;
    if (transaction.amount * purchaseSign > 0) {
      return OpenFinanceCardItemKind.purchase;
    }
    return transaction.operationType == 'PAGAMENTO'
        ? OpenFinanceCardItemKind.payment
        : OpenFinanceCardItemKind.refund;
  }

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

  /// Descrições de saídas da conta que não são gastos.
  static const _accountNonExpenseTerms = [
    'fatura',
    'aplicacao',
    'investimento',
    'transferencia entre contas',
  ];

  /// Categorias do Pluggy (em inglês) que não são gastos na conta corrente.
  static const _accountNonExpenseCategories = [
    'same person transfer',
    'investments',
    'credit card',
  ];

  static bool _isExpense(
    OpenFinanceAccount account,
    OpenFinanceTransaction transaction,
    OpenFinanceCategory? category,
    int purchaseSign,
  ) {
    if (account.isCreditCard) {
      return cardItemKind(transaction, purchaseSign) ==
          OpenFinanceCardItemKind.purchase;
    }
    if (_ignoredOperations.contains(transaction.operationType)) return false;
    if (transaction.amount >= 0) return false;
    if (transaction.operationType == 'PAGAMENTO_FATURA') return false;
    if (transaction.isSamePersonTransfer) return false;

    final categoryText = normalizeForMatching(
      [
        category?.rootDescription,
        category?.description,
        transaction.category,
      ].nonNulls.join(' | '),
    );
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
  ) {
    return ExternalExpense(
      externalId: transaction.id,
      description: itemDescription(transaction, category),
      value: transaction.accountAmount.abs(),
      category: lemeCategory(
        root: category?.rootDescription ?? transaction.category,
        leaf: category?.description ?? transaction.category,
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

  /// Descrição do item com a parcela, ex.: "MAGALU (2/10)".
  static String itemDescription(
    OpenFinanceTransaction transaction, [
    OpenFinanceCategory? category,
  ]) {
    final installment =
        (transaction.totalInstallments ?? 0) > 1 &&
            transaction.installmentNumber != null
        ? ' (${transaction.installmentNumber}/${transaction.totalInstallments})'
        : '';
    final description = transaction.description.isEmpty
        ? (category?.label ?? 'Gasto no Open Finance')
        : transaction.description;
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
