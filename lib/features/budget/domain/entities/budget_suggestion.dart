import 'package:equatable/equatable.dart';

class BudgetSuggestionItem extends Equatable {
  final String category;

  /// Parte do valor livre. A soma dos itens é igual ao valor livre.
  final double amount;
  final String? reason;

  const BudgetSuggestionItem({
    required this.category,
    required this.amount,
    this.reason,
  });

  @override
  List<Object?> get props => [category, amount, reason];
}

/// Divisão sugerida do valor livre. Nada é salvo até o usuário confirmar.
class BudgetSuggestion extends Equatable {
  /// `false` quando a IA falhou e a API respondeu com a divisão padrão, que
  /// não consome o limite do ciclo.
  final bool isFromAi;
  final String summary;
  final double distributable;

  /// Sugestões da IA restantes no ciclo.
  final int suggestionsLeft;
  final List<BudgetSuggestionItem> items;

  const BudgetSuggestion({
    required this.isFromAi,
    required this.summary,
    required this.distributable,
    required this.suggestionsLeft,
    required this.items,
  });

  String? reasonFor(String category) {
    for (final item in items) {
      if (item.category == category) return item.reason;
    }
    return null;
  }

  @override
  List<Object?> get props => [
    isFromAi,
    summary,
    distributable,
    suggestionsLeft,
    items,
  ];
}
