import 'package:equatable/equatable.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../domain/entities/open_finance_account.dart';

double? _double(Object? value) => (value as num?)?.toDouble();

DateTime? _dateTime(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

/// Fechamento e vencimento são dias ("2026-11-03"), sem fuso.
DateTime? _day(Object? value) => value is String ? parseApiDate(value) : null;

/// Conta de um banco vinculado, como a API do Leme manda em
/// `GET /users/{id}/open-finance/banks`. O `raw` é a conta como veio do Pluggy.
class OpenFinanceAccountModel extends Equatable {
  final Map<String, dynamic> json;

  const OpenFinanceAccountModel(this.json);

  factory OpenFinanceAccountModel.fromJson(Map<String, dynamic> json) {
    if (json['id'] is! String || json['itemId'] is! String) {
      throw const FormatException('Conta do Open Finance sem id ou itemId');
    }
    return OpenFinanceAccountModel(json);
  }

  Map<String, dynamic> toJson() => json;

  OpenFinanceAccountType get _type => switch (json['type']) {
    'CHECKING' => OpenFinanceAccountType.checking,
    'SAVINGS' => OpenFinanceAccountType.savings,
    'CREDIT_CARD' => OpenFinanceAccountType.creditCard,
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
      usedCreditLimit: _double(data['usedCreditLimit']),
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
    displayName: json['displayName'] as String? ?? '',
    productName: json['productName'] as String? ?? '',
    number: json['number'] as String? ?? '',
    lastDigits: json['lastDigits'] as String? ?? '',
    balance: _double(json['balance']) ?? 0,
    currencyCode: json['currencyCode'] as String? ?? 'BRL',
    owner: json['owner'] as String?,
    taxNumber: json['taxNumber'] as String?,
    createdAt: _dateTime(json['createdAt']),
    updatedAt: _dateTime(json['updatedAt']),
    canSync: json['canSync'] as bool? ?? false,
    bankData: _bankData,
    creditData: _creditData,
    raw: Map.unmodifiable(json['raw'] as Map<String, dynamic>? ?? const {}),
  );

  @override
  List<Object?> get props => [json];
}
