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

  OpenFinanceTransaction toEntity() {
    final payment = json['paymentData'] as Map<String, dynamic>?;
    final card = json['creditCardMetadata'] as Map<String, dynamic>?;
    return OpenFinanceTransaction(
      id: json['id'] as String,
      accountId: json['accountId'] as String? ?? '',
      description: (json['description'] as String? ?? '').trim(),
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
      installmentNumber: (card?['installmentNumber'] as num?)?.toInt(),
      totalInstallments: (card?['totalInstallments'] as num?)?.toInt(),
      cardNumber: card?['cardNumber'] as String?,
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
