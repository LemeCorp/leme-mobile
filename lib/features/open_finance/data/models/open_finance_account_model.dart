import 'package:equatable/equatable.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../domain/entities/open_finance_account.dart';

double? _double(Object? value) => (value as num?)?.toDouble();

DateTime? _dateTime(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

/// Fechamento e vencimento são dias: "2026-11-03" não pode virar dia 2 no
/// fuso do Brasil.
DateTime? _day(Object? value) => value is String ? parseApiDate(value) : null;

/// Conta do Pluggy, de `GET /accounts?itemId=`. Guarda também o JSON
/// original, mostrado no detalhe da conta.
class OpenFinanceAccountModel extends Equatable {
  final Map<String, dynamic> json;

  const OpenFinanceAccountModel(this.json);

  factory OpenFinanceAccountModel.fromJson(Map<String, dynamic> json) {
    if (json['id'] is! String || json['itemId'] is! String) {
      throw const FormatException('Conta do Pluggy sem id ou itemId');
    }
    return OpenFinanceAccountModel(json);
  }

  Map<String, dynamic> toJson() => json;

  OpenFinanceAccountType get _type => switch ((
    json['type'] as String?,
    json['subtype'] as String?,
  )) {
    (_, 'CHECKING_ACCOUNT') => OpenFinanceAccountType.checking,
    (_, 'SAVINGS_ACCOUNT') => OpenFinanceAccountType.savings,
    (_, 'CREDIT_CARD') || ('CREDIT', _) => OpenFinanceAccountType.creditCard,
    _ => OpenFinanceAccountType.other,
  };

  OpenFinanceBankData? get _bankData {
    final data = json['bankData'] as Map<String, dynamic>?;
    if (data == null) return null;
    return OpenFinanceBankData(
      transferNumber: data['transferNumber'] as String?,
      closingBalance: _double(data['closingBalance']),
      automaticallyInvestedBalance: _double(
        data['automaticallyInvestedBalance'],
      ),
      overdraftContractedLimit: _double(data['overdraftContractedLimit']),
      overdraftUsedLimit: _double(data['overdraftUsedLimit']),
      unarrangedOverdraftAmount: _double(data['unarrangedOverdraftAmount']),
    );
  }

  OpenFinanceCreditData? get _creditData {
    final data = json['creditData'] as Map<String, dynamic>?;
    if (data == null) return null;
    return OpenFinanceCreditData(
      level: data['level'] as String?,
      brand: data['brand'] as String?,
      balanceCloseDate: _day(data['balanceCloseDate']),
      balanceDueDate: _day(data['balanceDueDate']),
      creditLimit: _double(data['creditLimit']),
      availableCreditLimit: _double(data['availableCreditLimit']),
      minimumPayment: _double(data['minimumPayment']),
      balanceForeignCurrency: _double(data['balanceForeignCurrency']),
      isLimitFlexible: data['isLimitFlexible'] as bool?,
      status: data['status'] as String?,
      holderType: data['holderType'] as String?,
    );
  }

  OpenFinanceAccount toEntity() => OpenFinanceAccount(
    id: json['id'] as String,
    itemId: json['itemId'] as String,
    type: _type,
    name: json['name'] as String? ?? '',
    marketingName: json['marketingName'] as String?,
    number: json['number'] as String? ?? '',
    balance: _double(json['balance']) ?? 0,
    currencyCode: json['currencyCode'] as String? ?? 'BRL',
    owner: json['owner'] as String?,
    taxNumber: json['taxNumber'] as String?,
    createdAt: _dateTime(json['createdAt']),
    updatedAt: _dateTime(json['updatedAt']),
    bankData: _bankData,
    creditData: _creditData,
    raw: Map.unmodifiable(json),
  );

  @override
  List<Object?> get props => [json];
}
