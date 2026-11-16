import 'package:equatable/equatable.dart';

import '../../domain/entities/open_finance_transaction.dart';

/// Transação do Pluggy, de `GET /v2/transactions`.
class OpenFinanceTransactionModel extends Equatable {
  final Map<String, dynamic> json;

  const OpenFinanceTransactionModel(this.json);

  factory OpenFinanceTransactionModel.fromJson(Map<String, dynamic> json) {
    if (json['id'] is! String || json['date'] is! String) {
      throw const FormatException('Transação do Pluggy sem id ou data');
    }
    return OpenFinanceTransactionModel(json);
  }

  Map<String, dynamic> toJson() => json;

  static String? _document(Map<String, dynamic>? party) {
    final document = party?['documentNumber'] as Map<String, dynamic>?;
    final value = (document?['value'] as String?)?.replaceAll(
      RegExp(r'\D'),
      '',
    );
    return value == null || value.isEmpty ? null : value;
  }

  /// O Pluggy manda a data em UTC; vale o dia de lá, para "2026-11-10T00:00Z"
  /// não virar dia 9 no fuso do Brasil.
  static DateTime _day(String value) {
    final utc = DateTime.parse(value).toUtc();
    return DateTime(utc.year, utc.month, utc.day);
  }

  static final _dateOnly = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  /// Campos que podem vir só como dia ("2026-11-04") ou com hora; um dia
  /// solto não passa por UTC, senão viraria o dia anterior no Brasil.
  static DateTime? _dayOrNull(Object? value) {
    if (value is! String || value.isEmpty) return null;
    final match = _dateOnly.firstMatch(value);
    if (match != null) {
      return DateTime(
        int.parse(match[1]!),
        int.parse(match[2]!),
        int.parse(match[3]!),
      );
    }
    return DateTime.tryParse(value) == null ? null : _day(value);
  }

  static final _billPeriod = RegExp(r'^\d{4}-\d{2}$');

  /// "4/5" no fim da descrição ("Shopee *Loja 4/5"): parcela 4 de 5, para
  /// quando o banco não manda `installmentNumber`/`totalInstallments`.
  static final _installmentSuffix = RegExp(r'(\d{1,3})/(\d{1,3})\s*$');

  static (int, int)? _installmentFromDescription(String description) {
    final match = _installmentSuffix.firstMatch(description);
    if (match == null) return null;
    final number = int.parse(match[1]!);
    final total = int.parse(match[2]!);
    return total > 1 && number >= 1 && number <= total ? (number, total) : null;
  }

  /// "2026-12", ou nulo quando o Pluggy manda outra coisa.
  static String? _period(Object? value) =>
      value is String && _billPeriod.hasMatch(value) ? value : null;

  OpenFinanceTransaction toEntity() {
    final payment = json['paymentData'] as Map<String, dynamic>?;
    final card = json['creditCardMetadata'] as Map<String, dynamic>?;
    final description = (json['description'] as String? ?? '').trim();
    final installment =
        (card?['installmentNumber'] as num?)?.toInt() == null ||
            (card?['totalInstallments'] as num?)?.toInt() == null
        ? _installmentFromDescription(description)
        : null;
    return OpenFinanceTransaction(
      id: json['id'] as String,
      accountId: json['accountId'] as String? ?? '',
      description: description,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      currencyCode: json['currencyCode'] as String?,
      amountInAccountCurrency: (json['amountInAccountCurrency'] as num?)
          ?.toDouble(),
      date: _day(json['date'] as String),
      type: json['type'] as String? ?? 'DEBIT',
      status: json['status'] as String? ?? 'POSTED',
      categoryId: json['categoryId'] as String?,
      category: json['category'] as String?,
      operationType: json['operationType'] as String?,
      paymentMethod: payment?['paymentMethod'] as String?,
      payerDocument: _document(payment?['payer'] as Map<String, dynamic>?),
      receiverDocument: _document(
        payment?['receiver'] as Map<String, dynamic>?,
      ),
      installmentNumber:
          (card?['installmentNumber'] as num?)?.toInt() ?? installment?.$1,
      totalInstallments:
          (card?['totalInstallments'] as num?)?.toInt() ?? installment?.$2,
      cardNumber: card?['cardNumber'] as String?,
      billId: card?['billId'] as String?,
      billForecastDate: _period(card?['billForecastDate']),
      billPostDate: _dayOrNull(card?['billPostDate']),
      purchaseDate: _dayOrNull(card?['purchaseDate']),
      raw: Map.unmodifiable(json),
    );
  }

  @override
  List<Object?> get props => [json];
}

/// Categoria do Pluggy, de `GET /categories`.
class OpenFinanceCategoryModel extends Equatable {
  final String id;
  final String description;
  final String? descriptionTranslated;
  final String? parentId;
  final String? parentDescription;

  const OpenFinanceCategoryModel({
    required this.id,
    required this.description,
    this.descriptionTranslated,
    this.parentId,
    this.parentDescription,
  });

  factory OpenFinanceCategoryModel.fromJson(Map<String, dynamic> json) =>
      OpenFinanceCategoryModel(
        id: json['id'] as String,
        description: json['description'] as String? ?? '',
        descriptionTranslated: json['descriptionTranslated'] as String?,
        parentId: json['parentId'] as String?,
        parentDescription: json['parentDescription'] as String?,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'description': description,
    'descriptionTranslated': ?descriptionTranslated,
    'parentId': ?parentId,
    'parentDescription': ?parentDescription,
  };

  OpenFinanceCategory toEntity() => OpenFinanceCategory(
    id: id,
    description: description,
    descriptionTranslated: descriptionTranslated,
    parentId: parentId,
    parentDescription: parentDescription,
  );

  @override
  List<Object?> get props => [
    id,
    description,
    descriptionTranslated,
    parentId,
    parentDescription,
  ];
}
