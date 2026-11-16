import 'package:equatable/equatable.dart';

import '../../domain/entities/open_finance_bill.dart';

/// Fatura do cartão no Pluggy, de `GET /bills`.
class OpenFinanceBillModel extends Equatable {
  final Map<String, dynamic> json;

  const OpenFinanceBillModel(this.json);

  factory OpenFinanceBillModel.fromJson(Map<String, dynamic> json) {
    if (json['id'] is! String || _day(json['dueDate']) == null) {
      throw const FormatException('Fatura do Pluggy sem id ou vencimento');
    }
    return OpenFinanceBillModel(json);
  }

  Map<String, dynamic> toJson() => json;

  static final _dateOnly = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  /// O Pluggy manda as datas em UTC; vale o dia de lá. Um dia solto
  /// ("2026-11-03") não passa por UTC, senão viraria o dia anterior no
  /// Brasil (como em `OpenFinanceTransactionModel`).
  static DateTime? _day(Object? value) {
    if (value is! String || value.isEmpty) return null;
    final match = _dateOnly.firstMatch(value);
    if (match != null) {
      return DateTime(
        int.parse(match[1]!),
        int.parse(match[2]!),
        int.parse(match[3]!),
      );
    }
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return null;
    final utc = parsed.toUtc();
    return DateTime(utc.year, utc.month, utc.day);
  }

  OpenFinanceBill toEntity() {
    final charges = json['financeCharges'] as List<dynamic>? ?? const [];
    return OpenFinanceBill(
      id: json['id'] as String,
      dueDate: _day(json['dueDate'])!,
      closeDate: _day(json['billClosingDate']),
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
      currencyCode: json['totalAmountCurrencyCode'] as String?,
      minimumPayment: (json['minimumPaymentAmount'] as num?)?.toDouble(),
      financeCharges: charges.fold(
        0,
        (sum, charge) =>
            sum +
            (((charge as Map<String, dynamic>)['amount'] as num?)?.toDouble() ??
                0),
      ),
    );
  }

  @override
  List<Object?> get props => [json];
}
