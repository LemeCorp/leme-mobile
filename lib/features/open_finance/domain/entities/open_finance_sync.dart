/// Sincronização de gastos de uma conta, guardada no aparelho.
class OpenFinanceSyncSettings {
  /// Gastos do mês viram despesas no Leme.
  final bool enabled;
  final DateTime? lastSyncAt;

  /// Despesas que entraram na última sincronização.
  final int? lastImported;

  /// Cartão do Leme ligado a esta conta de cartão de crédito.
  final String? cardId;
  final String? cardName;

  /// Período buscado no Pluggy na última sincronização.
  final DateTime? periodFrom;
  final DateTime? periodTo;

  /// Cartões do Leme ligados à conta (o da conta e os virtuais), como
  /// "Ultraviolet Black •••• 8841".
  final List<String> linkedCards;

  const OpenFinanceSyncSettings({
    this.enabled = false,
    this.lastSyncAt,
    this.lastImported,
    this.cardId,
    this.cardName,
    this.periodFrom,
    this.periodTo,
    this.linkedCards = const [],
  });

  OpenFinanceSyncSettings copyWith({
    bool? enabled,
    DateTime? lastSyncAt,
    int? lastImported,
    String? cardId,
    String? cardName,
    DateTime? periodFrom,
    DateTime? periodTo,
    List<String>? linkedCards,
  }) => OpenFinanceSyncSettings(
    enabled: enabled ?? this.enabled,
    lastSyncAt: lastSyncAt ?? this.lastSyncAt,
    lastImported: lastImported ?? this.lastImported,
    cardId: cardId ?? this.cardId,
    cardName: cardName ?? this.cardName,
    periodFrom: periodFrom ?? this.periodFrom,
    periodTo: periodTo ?? this.periodTo,
    linkedCards: linkedCards ?? this.linkedCards,
  );
}

/// Como foi a sincronização de uma conta.
class OpenFinanceAccountSync {
  final String accountId;

  /// Despesas novas (ou corrigidas) no Leme nesta rodada.
  final int imported;

  /// Gastos do período enviados ao Leme, novos ou que já estavam lá.
  final int synced;

  /// Transações que o Pluggy devolveu no período.
  final int found;

  /// Período buscado no Pluggy: o ciclo de despesas do usuário.
  final DateTime? from;
  final DateTime? to;

  /// Motivo, quando a conta não sincronizou.
  final String? error;

  const OpenFinanceAccountSync({
    required this.accountId,
    this.imported = 0,
    this.synced = 0,
    this.found = 0,
    this.from,
    this.to,
    this.error,
  });

  bool get failed => error != null;
}

/// Resultado de uma rodada de sincronização.
class OpenFinanceSyncReport {
  final List<OpenFinanceAccountSync> accounts;

  const OpenFinanceSyncReport(this.accounts);

  static const empty = OpenFinanceSyncReport([]);

  int get imported =>
      accounts.fold(0, (sum, account) => sum + account.imported);

  OpenFinanceAccountSync? of(String accountId) =>
      accounts.where((account) => account.accountId == accountId).firstOrNull;
}
