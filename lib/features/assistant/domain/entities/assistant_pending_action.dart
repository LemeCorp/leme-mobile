import 'package:equatable/equatable.dart';

import 'assistant_draft.dart';

/// Despesa parecida que já existe (`duplicateWarning.matches`).
class AssistantDuplicateMatch extends Equatable {
  final String id;
  final String description;
  final double value;
  final String date;

  /// `MANUAL` ou `OPEN_FINANCE`.
  final String source;

  const AssistantDuplicateMatch({
    required this.id,
    required this.description,
    required this.value,
    required this.date,
    required this.source,
  });

  bool get isOpenFinance => source == 'OPEN_FINANCE';

  @override
  List<Object?> get props => [id, description, value, date, source];
}

class AssistantDuplicateWarning extends Equatable {
  final String message;
  final List<AssistantDuplicateMatch> matches;

  const AssistantDuplicateWarning({
    required this.message,
    this.matches = const [],
  });

  @override
  List<Object?> get props => [message, matches];
}

/// Ação que o Timão propõe e só o servidor executa depois do "confirmar".
class AssistantPendingAction extends Equatable {
  final String actionId;

  /// Hoje só `create_expense`.
  final String type;
  final DateTime? expiresAt;
  final AssistantDraft draft;
  final AssistantDuplicateWarning? duplicateWarning;

  /// Campos que o Timão ainda precisa; não vazio = não dá para confirmar.
  final List<String> missingFields;

  const AssistantPendingAction({
    required this.actionId,
    required this.type,
    required this.draft,
    this.expiresAt,
    this.duplicateWarning,
    this.missingFields = const [],
  });

  @override
  List<Object?> get props => [
    actionId,
    type,
    expiresAt,
    draft,
    duplicateWarning,
    missingFields,
  ];
}
