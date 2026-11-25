import 'package:equatable/equatable.dart';

import '../../domain/entities/open_finance_bank.dart';
import 'open_finance_account_model.dart';

/// Banco vinculado com as contas, como a API do Leme manda. O nome e a cor
/// já vêm resolvidos (pelo MeuPluggy, saem das contas).
class OpenFinanceBankModel extends Equatable {
  final Map<String, dynamic> json;

  const OpenFinanceBankModel(this.json);

  factory OpenFinanceBankModel.fromJson(Map<String, dynamic> json) {
    if (json['itemId'] is! String) {
      throw const FormatException('Banco vinculado sem itemId');
    }
    return OpenFinanceBankModel(json);
  }

  Map<String, dynamic> toJson() => json;

  OpenFinanceBank toEntity() {
    final lastUpdatedAt = json['lastUpdatedAt'] as String?;
    final name = json['name'] as String? ?? 'Banco vinculado';
    return OpenFinanceBank(
      itemId: json['itemId'] as String,
      name: name,
      connectorName: json['connectorName'] as String? ?? name,
      primaryColor: json['primaryColor'] as String?,
      status: json['status'] as String?,
      lastUpdatedAt: lastUpdatedAt == null
          ? null
          : DateTime.tryParse(lastUpdatedAt),
      accounts: List.unmodifiable([
        for (final account in json['accounts'] as List<dynamic>? ?? const [])
          OpenFinanceAccountModel.fromJson(
            account as Map<String, dynamic>,
          ).toEntity(),
      ]),
    );
  }

  @override
  List<Object?> get props => [json];
}
