import 'package:equatable/equatable.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../domain/entities/open_finance_sync.dart';

/// Dias ("2026-11-05"), sem fuso.
DateTime? _day(Object? value) => value is String ? parseApiDate(value) : null;

int _int(Object? value) => (value as num?)?.toInt() ?? 0;

/// Resultado de uma rodada de sincronização, conta a conta.
class OpenFinanceSyncReportModel extends Equatable {
  final Map<String, dynamic> json;

  const OpenFinanceSyncReportModel(this.json);

  factory OpenFinanceSyncReportModel.fromJson(Map<String, dynamic> json) =>
      OpenFinanceSyncReportModel(json);

  Map<String, dynamic> toJson() => json;

  static OpenFinanceAccountSync _account(Map<String, dynamic> json) =>
      OpenFinanceAccountSync(
        accountId: json['accountId'] as String,
        imported: _int(json['imported']),
        synced: _int(json['synced']),
        found: _int(json['found']),
        from: _day(json['from']),
        to: _day(json['to']),
        error: json['error'] as String?,
      );

  OpenFinanceSyncReport toEntity() => OpenFinanceSyncReport([
    for (final account in json['accounts'] as List<dynamic>? ?? const [])
      _account(account as Map<String, dynamic>),
  ]);

  @override
  List<Object?> get props => [json];
}
