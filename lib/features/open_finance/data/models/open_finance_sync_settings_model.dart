import 'package:equatable/equatable.dart';

import '../../domain/entities/open_finance_sync.dart';

/// Sincronização de uma conta como fica guardada no aparelho.
class OpenFinanceSyncSettingsModel extends Equatable {
  final bool enabled;
  final DateTime? lastSyncAt;
  final int? lastImported;
  final String? cardId;
  final String? cardName;
  final DateTime? periodFrom;
  final DateTime? periodTo;
  final List<String> linkedCards;

  const OpenFinanceSyncSettingsModel({
    required this.enabled,
    this.lastSyncAt,
    this.lastImported,
    this.cardId,
    this.cardName,
    this.periodFrom,
    this.periodTo,
    this.linkedCards = const [],
  });

  /// Dias do período, guardados sem fuso ("2026-11-05").
  static String? _day(DateTime? date) => date == null
      ? null
      : '${date.year.toString().padLeft(4, '0')}-'
            '${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')}';

  static DateTime? _parseDay(Object? value) {
    if (value is! String) return null;
    final date = DateTime.tryParse(value);
    return date == null ? null : DateTime(date.year, date.month, date.day);
  }

  factory OpenFinanceSyncSettingsModel.fromEntity(
    OpenFinanceSyncSettings settings,
  ) => OpenFinanceSyncSettingsModel(
    enabled: settings.enabled,
    lastSyncAt: settings.lastSyncAt,
    lastImported: settings.lastImported,
    cardId: settings.cardId,
    cardName: settings.cardName,
    periodFrom: settings.periodFrom,
    periodTo: settings.periodTo,
    linkedCards: settings.linkedCards,
  );

  factory OpenFinanceSyncSettingsModel.fromJson(Map<String, dynamic> json) {
    final lastSyncAt = json['lastSyncAt'] as String?;
    return OpenFinanceSyncSettingsModel(
      enabled: json['enabled'] as bool? ?? false,
      lastSyncAt: lastSyncAt == null ? null : DateTime.tryParse(lastSyncAt),
      lastImported: (json['lastImported'] as num?)?.toInt(),
      cardId: json['cardId'] as String?,
      cardName: json['cardName'] as String?,
      periodFrom: _parseDay(json['periodFrom']),
      periodTo: _parseDay(json['periodTo']),
      linkedCards: [
        for (final card in json['linkedCards'] as List<dynamic>? ?? const [])
          if (card is String) card,
      ],
    );
  }

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'lastSyncAt': ?lastSyncAt?.toUtc().toIso8601String(),
    'lastImported': ?lastImported,
    'cardId': ?cardId,
    'cardName': ?cardName,
    'periodFrom': ?_day(periodFrom),
    'periodTo': ?_day(periodTo),
    if (linkedCards.isNotEmpty) 'linkedCards': linkedCards,
  };

  OpenFinanceSyncSettings toEntity() => OpenFinanceSyncSettings(
    enabled: enabled,
    lastSyncAt: lastSyncAt,
    lastImported: lastImported,
    cardId: cardId,
    cardName: cardName,
    periodFrom: periodFrom,
    periodTo: periodTo,
    linkedCards: linkedCards,
  );

  @override
  List<Object?> get props => [
    enabled,
    lastSyncAt,
    lastImported,
    cardId,
    cardName,
    periodFrom,
    periodTo,
    linkedCards,
  ];
}
