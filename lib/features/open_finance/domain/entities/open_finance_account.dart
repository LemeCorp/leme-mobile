enum OpenFinanceAccountType { checking, savings, creditCard, other }

/// Dados das contas bancárias. Todos opcionais: cada banco manda o que tem.
class OpenFinanceBankData {
  /// Agência e conta para transferências, ex.: "0001/1234567-8".
  final String? transferNumber;
  final double? closingBalance;
  final double? automaticallyInvestedBalance;
  final double? overdraftContractedLimit;
  final double? overdraftUsedLimit;
  final double? unarrangedOverdraftAmount;

  const OpenFinanceBankData({
    this.transferNumber,
    this.closingBalance,
    this.automaticallyInvestedBalance,
    this.overdraftContractedLimit,
    this.overdraftUsedLimit,
    this.unarrangedOverdraftAmount,
  });
}

/// Dados dos cartões de crédito. Todos opcionais: cada banco manda o que tem.
class OpenFinanceCreditData {
  /// Nível do cartão, ex.: "BLACK", "PLATINUM".
  final String? level;

  /// Bandeira, ex.: "MASTERCARD", "VISA".
  final String? brand;
  final DateTime? balanceCloseDate;
  final DateTime? balanceDueDate;
  final double? creditLimit;
  final double? availableCreditLimit;

  /// Parte do limite em uso, quando o banco informa limite e disponível.
  final double? usedCreditLimit;
  final double? minimumPayment;
  final double? balanceForeignCurrency;
  final bool? isLimitFlexible;

  /// `ACTIVE`, `BLOCKED` ou `CANCELLED`.
  final String? status;

  /// `MAIN` ou `ADDITIONAL`.
  final String? holderType;

  const OpenFinanceCreditData({
    this.level,
    this.brand,
    this.balanceCloseDate,
    this.balanceDueDate,
    this.creditLimit,
    this.availableCreditLimit,
    this.usedCreditLimit,
    this.minimumPayment,
    this.balanceForeignCurrency,
    this.isLimitFlexible,
    this.status,
    this.holderType,
  });
}

/// Conta de um banco vinculado no Pluggy, como a API do Leme manda.
class OpenFinanceAccount {
  final String id;

  /// Banco vinculado (item do Pluggy) de onde a conta veio.
  final String itemId;
  final OpenFinanceAccountType type;

  /// Nome que o banco informa.
  final String name;

  /// Nome comercial, quando o banco informa (ex.: "NuConta").
  final String? marketingName;

  /// Nome comercial, ou o nome que o banco informa.
  final String displayName;

  /// Nome do produto, pronto para mostrar ("Ultraviolet Black"). Vazio
  /// quando o banco manda só a razão social.
  final String productName;

  /// Número da conta; nos cartões, só os últimos dígitos.
  final String number;

  /// Últimos 4 dígitos, para "•••• 4321".
  final String lastDigits;

  /// Saldo disponível nas contas e fatura atual nos cartões.
  final double balance;
  final String currencyCode;
  final String? owner;

  /// CPF ou CNPJ do titular.
  final String? taxNumber;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Conta corrente e cartão sincronizam gastos.
  final bool canSync;
  final OpenFinanceBankData? bankData;
  final OpenFinanceCreditData? creditData;

  /// A conta como veio do Pluggy, campo a campo.
  final Map<String, Object?> raw;

  const OpenFinanceAccount({
    required this.id,
    required this.itemId,
    required this.type,
    required this.name,
    required this.number,
    required this.balance,
    this.marketingName,
    this.displayName = '',
    this.productName = '',
    this.lastDigits = '',
    this.currencyCode = 'BRL',
    this.owner,
    this.taxNumber,
    this.createdAt,
    this.updatedAt,
    this.canSync = false,
    this.bankData,
    this.creditData,
    this.raw = const {},
  });

  bool get isCreditCard => type == OpenFinanceAccountType.creditCard;
}
