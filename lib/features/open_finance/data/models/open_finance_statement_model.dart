import 'package:equatable/equatable.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../domain/entities/open_finance_statement.dart';

double _double(Object? value) => (value as num?)?.toDouble() ?? 0;

/// Dias ("2026-11-05"), sem fuso.
DateTime _day(Object? value) =>
    (value is String ? parseApiDate(value) : null) ??
    (throw const FormatException('Fatura do Open Finance sem data'));

/// A fatura do mês do cartão, como a API do Leme monta em
/// `GET /users/{id}/open-finance/accounts/{accountId}/statement`.
class OpenFinanceStatementModel extends Equatable {
  final Map<String, dynamic> json;

  const OpenFinanceStatementModel(this.json);

  factory OpenFinanceStatementModel.fromJson(Map<String, dynamic> json) =>
      OpenFinanceStatementModel(json);

  Map<String, dynamic> toJson() => json;

  static OpenFinanceCardItemKind _kind(Object? value) => switch (value) {
    'REFUND' => OpenFinanceCardItemKind.refund,
    'PAYMENT' => OpenFinanceCardItemKind.payment,
    'EARLY_PAYMENT' => OpenFinanceCardItemKind.earlyPayment,
    'FEE' => OpenFinanceCardItemKind.fee,
    _ => OpenFinanceCardItemKind.purchase,
  };

  static OpenFinanceStatementItem _item(Map<String, dynamic> json) =>
      OpenFinanceStatementItem(
        id: json['id'] as String,
        date: _day(json['date']),
        kind: _kind(json['kind']),
        description: json['description'] as String? ?? '',
        value: _double(json['value']),
        billValue: _double(json['billValue']),
        cardDigits: json['cardDigits'] as String? ?? '',
        isVirtualCard: json['isVirtualCard'] as bool? ?? false,
      );

  OpenFinanceStatement toEntity() => OpenFinanceStatement(
    from: _day(json['from']),
    to: _day(json['to']),
    fetchedFrom: _day(json['fetchedFrom'] ?? json['from']),
    fetchedCount: (json['fetchedCount'] as num?)?.toInt() ?? 0,
    billTotal: (json['billTotal'] as num?)?.toDouble(),
    purchases: _double(json['purchases']),
    refunds: _double(json['refunds']),
    earlyPayments: _double(json['earlyPayments']),
    fees: _double(json['fees']),
    payments: _double(json['payments']),
    total: _double(json['total']),
    expensesTotal: _double(json['expensesTotal']),
    leftOutInstallments: (json['leftOutInstallments'] as num?)?.toInt() ?? 0,
    items: List.unmodifiable([
      for (final item in json['items'] as List<dynamic>? ?? const [])
        _item(item as Map<String, dynamic>),
    ]),
    diagnostics: Map.unmodifiable(
      json['diagnostics'] as Map<String, dynamic>? ?? const {},
    ),
    billCsv: json['billCsv'] as String? ?? '',
  );

  @override
  List<Object?> get props => [json];
}
