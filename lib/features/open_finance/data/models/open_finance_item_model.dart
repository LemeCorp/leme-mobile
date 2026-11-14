import 'package:equatable/equatable.dart';

import '../../domain/entities/open_finance_account.dart';
import '../../domain/entities/open_finance_bank.dart';
import 'open_finance_institutions.dart';

/// Banco vinculado (item) do Pluggy, de `GET /items/{id}`: o conector (nome
/// e cor da marca), o status e a última sincronização.
class OpenFinanceItemModel extends Equatable {
  final String id;
  final String connectorName;
  final String? primaryColor;
  final String? status;
  final DateTime? lastUpdatedAt;

  const OpenFinanceItemModel({
    required this.id,
    required this.connectorName,
    this.primaryColor,
    this.status,
    this.lastUpdatedAt,
  });

  factory OpenFinanceItemModel.fromJson(Map<String, dynamic> json) {
    final connector = json['connector'] as Map<String, dynamic>?;
    final lastUpdatedAt = json['lastUpdatedAt'] as String?;
    return OpenFinanceItemModel(
      id: json['id'] as String,
      connectorName: connector?['name'] as String? ?? 'Banco vinculado',
      primaryColor: connector?['primaryColor'] as String?,
      status: json['status'] as String?,
      lastUpdatedAt: lastUpdatedAt == null
          ? null
          : DateTime.tryParse(lastUpdatedAt),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'connector': {'name': connectorName, 'primaryColor': primaryColor},
    'status': status,
    'lastUpdatedAt': lastUpdatedAt?.toUtc().toIso8601String(),
  };

  OpenFinanceBank toEntity(List<OpenFinanceAccount> accounts) {
    final institution = _institution(accounts);
    return OpenFinanceBank(
      itemId: id,
      name: institution.name,
      connectorName: connectorName,
      primaryColor: institution.color,
      status: status,
      lastUpdatedAt: lastUpdatedAt,
      accounts: List.unmodifiable(accounts),
    );
  }

  /// Pelo MeuPluggy, o banco sai das contas: um banco conhecido citado
  /// nelas, ou a razão social. Nos outros conectores, é o próprio conector.
  OpenFinanceInstitution _institution(List<OpenFinanceAccount> accounts) {
    if (!isAggregatorConnector(connectorName)) {
      return (name: connectorName, color: primaryColor);
    }
    final known = knownInstitutionIn([
      for (final account in accounts) ...[account.name, ?account.marketingName],
    ]);
    if (known != null) return known;

    final company = accounts
        .where((account) => account.hasCompanyName)
        .map((account) => companyShortName(account.name))
        .nonNulls
        .firstOrNull;
    return company == null
        ? (name: connectorName, color: primaryColor)
        : (name: company, color: null);
  }

  @override
  List<Object?> get props => [
    id,
    connectorName,
    primaryColor,
    status,
    lastUpdatedAt,
  ];
}
