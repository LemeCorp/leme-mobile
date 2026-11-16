import 'package:equatable/equatable.dart';

import '../../../../core/formatters/display_formatters.dart';
import '../../domain/entities/open_finance_sync.dart';

DateTime? _instant(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

/// Dias ("2026-11-05"), sem fuso.
DateTime? _day(Object? value) => value is String ? parseApiDate(value) : null;

/// Sincronização de uma conta, como a API do Leme guarda.
class OpenFinanceSyncSettingsModel extends Equatable {
  final Map<String, dynamic> json;

  const OpenFinanceSyncSettingsModel(this.json);

  factory OpenFinanceSyncSettingsModel.fromJson(Map<String, dynamic> json) =>
      OpenFinanceSyncSettingsModel(json);

  Map<String, dynamic> toJson() => json;

  OpenFinanceSyncSettings toEntity() => OpenFinanceSyncSettings(
    enabled: json['enabled'] as bool? ?? false,
    lastSyncAt: _instant(json['lastSyncAt']),
    lastImported: (json['lastImported'] as num?)?.toInt(),
    cardId: json['cardId'] as String?,
    cardName: json['cardName'] as String?,
    periodFrom: _day(json['periodFrom']),
    periodTo: _day(json['periodTo']),
    linkedCards: [
      for (final card in json['linkedCards'] as List<dynamic>? ?? const [])
        if (card is String) card,
    ],
  );

  @override
  List<Object?> get props => [json];
}
