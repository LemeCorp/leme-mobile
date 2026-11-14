/// Transação de uma conta no Pluggy.
class OpenFinanceTransaction {
  final String id;
  final String accountId;
  final String description;

  /// Como o Pluggy manda: no cartão, compra é positiva e pagamento é
  /// negativo; na conta, saída é negativa. Em compra internacional, vem na
  /// moeda da compra ([currencyCode]).
  final double amount;

  /// Moeda de [amount], ex.: "BRL", "USD".
  final String? currencyCode;

  /// Valor convertido para a moeda da conta, nas compras internacionais.
  final double? amountInAccountCurrency;

  /// Dia da transação (sem fuso: o Pluggy manda em UTC).
  final DateTime date;

  /// `DEBIT` ou `CREDIT`.
  final String type;

  /// `POSTED` ou `PENDING` (fatura aberta, por exemplo).
  final String status;
  final String? categoryId;

  /// Categoria em inglês, como o Pluggy manda (ex.: "Food delivery").
  final String? category;

  /// Ex.: `PIX`, `BOLETO`, `CARTAO`, `PAGAMENTO_FATURA`, `ESTORNO`.
  final String? operationType;

  /// `PIX`, `TED`, `DOC` ou `BOLETO`, quando o banco manda.
  final String? paymentMethod;

  /// CPF/CNPJ de quem paga e de quem recebe, quando o banco manda.
  final String? payerDocument;
  final String? receiverDocument;
  final int? installmentNumber;
  final int? totalInstallments;

  /// Cartão usado, nas contas de cartão: pode ser um virtual ou adicional,
  /// diferente do número da conta.
  final String? cardNumber;

  const OpenFinanceTransaction({
    required this.id,
    required this.accountId,
    required this.description,
    required this.amount,
    required this.date,
    this.currencyCode,
    this.amountInAccountCurrency,
    this.type = 'DEBIT',
    this.status = 'POSTED',
    this.categoryId,
    this.category,
    this.operationType,
    this.paymentMethod,
    this.payerDocument,
    this.receiverDocument,
    this.installmentNumber,
    this.totalInstallments,
    this.cardNumber,
  });

  /// Últimos 4 dígitos de [cardNumber]; vazio quando o Pluggy não manda.
  String get cardDigits {
    final digits = (cardNumber ?? '').replaceAll(RegExp(r'\D'), '');
    return digits.length > 4 ? digits.substring(digits.length - 4) : digits;
  }

  /// Valor na moeda da conta (o convertido, nas compras internacionais), com
  /// o sinal de [amount], que segue a convenção da conta.
  double get accountAmount {
    final converted = amountInAccountCurrency;
    if (converted == null || converted == 0) return amount;
    return amount < 0 ? -converted.abs() : converted.abs();
  }

  /// Pix ou TED para uma conta do mesmo CPF/CNPJ, com ou sem pontuação.
  bool get isSamePersonTransfer {
    String digits(String? document) =>
        (document ?? '').replaceAll(RegExp(r'\D'), '');
    final payer = digits(payerDocument);
    return payer.isNotEmpty && payer == digits(receiverDocument);
  }
}

/// Categoria do Pluggy, de `GET /categories`.
class OpenFinanceCategory {
  final String id;

  /// Nome em inglês (ex.: "Food delivery").
  final String description;

  /// Nome em português, quando o Pluggy manda.
  final String? descriptionTranslated;
  final String? parentId;

  /// Categoria de cima, em inglês (ex.: "Food and drinks").
  final String? parentDescription;

  const OpenFinanceCategory({
    required this.id,
    required this.description,
    this.descriptionTranslated,
    this.parentId,
    this.parentDescription,
  });

  /// Nome para a tela: o português, ou o inglês.
  String get label {
    final translated = descriptionTranslated?.trim() ?? '';
    return translated.isNotEmpty ? translated : description;
  }

  /// Categoria de primeiro nível, em inglês.
  String get rootDescription => parentDescription ?? description;
}
