import 'package:equatable/equatable.dart';

/// Rascunho de despesa proposto pelo Timão (`pendingAction.draft`).
///
/// Enquanto o Timão ainda precisa de dados, os campos que faltam vêm `null`.
class AssistantDraft extends Equatable {
  final String? description;
  final double? value;

  /// `FOOD`, `HOUSING`… (os mesmos valores do formulário de despesa).
  final String? category;

  /// `PIX`, `CREDIT_CARD`…
  final String? paymentMethod;
  final String? cardId;

  /// Só vale para `CREDIT_CARD`.
  final int? installments;

  /// `YYYY-MM-DD`.
  final String? date;

  const AssistantDraft({
    this.description,
    this.value,
    this.category,
    this.paymentMethod,
    this.cardId,
    this.installments,
    this.date,
  });

  /// Campos que o usuário corrigiu, no formato que o `confirm` aceita
  /// (`{draft: {...}}`). O que é `null` não vai: o servidor mantém o dele.
  Map<String, dynamic> toJson() => {
    'description': ?description,
    'value': ?value,
    'category': ?category,
    'paymentMethod': ?paymentMethod,
    'cardId': ?cardId,
    'installments': ?installments,
    'date': ?date,
  };

  @override
  List<Object?> get props => [
    description,
    value,
    category,
    paymentMethod,
    cardId,
    installments,
    date,
  ];
}
