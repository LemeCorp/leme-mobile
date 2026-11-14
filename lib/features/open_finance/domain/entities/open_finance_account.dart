enum OpenFinanceAccountType { checking, savings, creditCard, other }

/// Razão social ("Nu Pagamentos S.A. - Instituição de Pagamento"), e não
/// nome de produto.
final _companyName = RegExp(
  r'\bS\.?/?A\.?(?=\s|$|-|,)|\bLTDA\b|institui[çc][ãa]o de pagamento|'
  r'sociedade de cr[ée]dito',
  caseSensitive: false,
);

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
    this.minimumPayment,
    this.balanceForeignCurrency,
    this.isLimitFlexible,
    this.status,
    this.holderType,
  });

  /// Parte do limite em uso, quando o banco informa limite e disponível.
  double? get usedCreditLimit {
    final limit = creditLimit;
    final available = availableCreditLimit;
    if (limit == null || available == null) return null;
    return (limit - available).clamp(0, limit).toDouble();
  }
}

/// Conta de um banco vinculado no Pluggy.
class OpenFinanceAccount {
  final String id;

  /// Banco vinculado (item do Pluggy) de onde a conta veio.
  final String itemId;
  final OpenFinanceAccountType type;

  /// Nome que o banco informa.
  final String name;

  /// Nome comercial, quando o banco informa (ex.: "NuConta").
  final String? marketingName;

  /// Número da conta; nos cartões, só os últimos dígitos.
  final String number;

  /// Saldo disponível nas contas e fatura atual nos cartões.
  final double balance;
  final String currencyCode;
  final String? owner;

  /// CPF ou CNPJ do titular.
  final String? taxNumber;
  final DateTime? createdAt;
  final DateTime? updatedAt;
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
    this.currencyCode = 'BRL',
    this.owner,
    this.taxNumber,
    this.createdAt,
    this.updatedAt,
    this.bankData,
    this.creditData,
    this.raw = const {},
  });

  bool get isCreditCard => type == OpenFinanceAccountType.creditCard;

  /// Pelo Open Finance, algumas contas vêm com a razão social do banco no
  /// lugar do nome.
  bool get hasCompanyName => _companyName.hasMatch(name);

  /// Nome do produto, pronto para mostrar: o nome comercial, ou o nome com
  /// maiúsculas ("ultraviolet-black" → "Ultraviolet Black"). Vazio quando o
  /// banco manda só a razão social.
  String get productName {
    final name = displayName;
    if (name.isEmpty || (marketingName == null && hasCompanyName)) return '';
    if (name != name.toLowerCase()) return name;
    return name
        .split(RegExp(r'[\s_\-]+'))
        .where((word) => word.isNotEmpty)
        .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }

  /// Nome comercial, ou o nome que o banco informa.
  String get displayName {
    final marketing = marketingName?.trim() ?? '';
    return marketing.isNotEmpty ? marketing : name.trim();
  }

  /// Últimos 4 dígitos, para "•••• 4321".
  String get lastDigits {
    final digits = number.replaceAll(RegExp(r'\D'), '');
    return digits.length > 4 ? digits.substring(digits.length - 4) : digits;
  }
}
