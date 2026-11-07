import 'package:equatable/equatable.dart';

/// Quem definiu a divisão do planejamento.
enum BudgetSource {
  manual('MANUAL'),
  ai('AI');

  final String value;
  const BudgetSource(this.value);

  static BudgetSource fromString(String? value) => BudgetSource.values
      .firstWhere((e) => e.value == value, orElse: () => BudgetSource.manual);
}

/// Situação da categoria: amarelo a partir de 80% do planejado e vermelho ao
/// atingir 100%. Quem decide é o backend.
enum BudgetCategoryStatus {
  green,
  yellow,
  red;

  static BudgetCategoryStatus fromString(String? value) =>
      BudgetCategoryStatus.values.firstWhere(
        (e) => e.name.toUpperCase() == value,
        orElse: () => BudgetCategoryStatus.green,
      );
}

/// Planejado e realizado de uma categoria no ciclo.
class BudgetCategory extends Equatable {
  /// Código da API, o mesmo das despesas (ver `categoryOption`).
  final String category;

  /// [reserved] + [allocated]. Zero significa fora do planejamento.
  final double planned;

  /// O que já estava comprometido na categoria ao salvar.
  final double reserved;

  /// Parte do valor livre distribuída à categoria.
  final double allocated;

  /// Comprometido na categoria neste ciclo, até agora.
  final double spent;

  /// [planned] - [spent]. Negativo: passou do planejado.
  final double remaining;
  final double dailyRemaining;
  final BudgetCategoryStatus status;

  const BudgetCategory({
    required this.category,
    required this.planned,
    required this.reserved,
    required this.allocated,
    required this.spent,
    required this.remaining,
    required this.dailyRemaining,
    required this.status,
  });

  bool get isUnplanned => planned <= 0;
  bool get isOverPlanned => remaining < 0;

  /// Categoria que só reserva compromissos: atingi-los é o esperado.
  bool get isCommitmentsOnly => allocated <= 0 && !isUnplanned;

  double get progress {
    if (planned > 0) return spent / planned;
    return spent > 0 ? 1 : 0;
  }

  @override
  List<Object?> get props => [
    category,
    planned,
    reserved,
    allocated,
    spent,
    remaining,
    dailyRemaining,
    status,
  ];
}

/// Planejamento salvo do ciclo, com o realizado até agora.
class BudgetPlan extends Equatable {
  final String id;
  final BudgetSource source;

  /// Salário e meta de economia de quando o planejamento foi salvo.
  final double income;
  final double savingsGoal;
  final double totalPlanned;
  final double totalSpent;
  final double totalRemaining;
  final DateTime updatedAt;
  final List<BudgetCategory> items;

  const BudgetPlan({
    required this.id,
    required this.source,
    required this.income,
    required this.savingsGoal,
    required this.totalPlanned,
    required this.totalSpent,
    required this.totalRemaining,
    required this.updatedAt,
    required this.items,
  });

  double get progress => totalPlanned > 0 ? totalSpent / totalPlanned : 0;

  Map<String, double> get plannedByCategory => {
    for (final item in items) item.category: item.planned,
  };

  @override
  List<Object?> get props => [
    id,
    source,
    income,
    savingsGoal,
    totalPlanned,
    totalSpent,
    totalRemaining,
    updatedAt,
    items,
  ];
}
